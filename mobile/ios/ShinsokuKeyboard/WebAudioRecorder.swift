import Foundation
import OSLog
import UIKit
import WebKit

/// In-keyboard capture (kb-inline-01 K1), adapted from Hisoyaka `app/ios/HisoyakaKeyboard/WebAudioRecorder.swift`.
/// A keyboard extension can't open the microphone with AVAudioSession, but a hidden WKWebView can with
/// `getUserMedia`, under the app's microphone permission (needs Full Access; not an Apple-sanctioned API, so the
/// "Record inside the keyboard" setting is the kill switch).
///
/// Differences from Hisoyaka: no recovery journal here (K4 adds it in front of `onAudio`), and audio is delivered
/// as 16 kHz mono PCM16 (the providers' format) through `PCMResampler`.
///
/// The page is a local string: the only navigation allowed is its own initial load (base URL
/// https://localhost/, never fetched); links, redirects, frames and any other load are cancelled. The page has no
/// `src`, no fetch: audio leaves only through the native message handler.
///
/// Dead-man both ways (KB2): the page stops its own tracks when the native side hasn't pinged for 3 s; the native
/// side stops when the page hasn't sent audio for 3 s. No audio before `startTimeout` → `.failed(.startTimeout)`.
@MainActor
final class WebAudioRecorder: NSObject {
    enum Failure: Error, Equatable {
        /// getUserMedia rejected (`NotAllowedError` = no microphone permission for the app).
        case denied(String)
        case startTimeout
        case webView(String)

        var isMicDenied: Bool {
            if case .denied(let name) = self { return name == "NotAllowedError" || name == "SecurityError" }
            return false
        }
    }

    enum Event: Equatable {
        /// The page is capturing at `sampleRate` (before resampling).
        case started(sampleRate: Double)
        /// Capture ended. `reason`: the caller's reason, `no_audio` (native dead-man), `deadman` (page dead-man),
        /// `web_process_ended`, or `page`.
        case stopped(reason: String, seconds: Double)
        case failed(Failure)
    }

    static let startTimeout: TimeInterval = 5
    static let deadManSeconds: TimeInterval = 3
    static let pingInterval: TimeInterval = 1

    var onEvent: ((Event) -> Void)?
    /// Each chunk (≈ 85 ms) as 16 kHz mono little-endian PCM16.
    var onAudio: ((Data) -> Void)?
    private(set) var isRunning = false
    /// Microphone level 0…1 of the last chunk (for a level meter, K5).
    private(set) var level: Float = 0

    private var webView: WKWebView?
    private var resampler: PCMResampler?
    private var sampleRate: Double = 48_000
    private var frames = 0
    private var pingTimer: Timer?
    private var startTimer: Timer?
    private var lastChunk = Date()
    /// Set once the local page's load was allowed; nothing else may load in this web view.
    private var pageLoaded = false
    private static let baseURL = URL(string: "https://localhost/")!
    private static let handlerName = "sk"
    private static let log = Logger(subsystem: "net.potafree.shinsoku.keyboard", category: "capture")

    /// Starts capture; `host` is a view of the keyboard (the web view must be in the view tree to run; 1×1 pt,
    /// practically invisible, no interaction).
    func start(in host: UIView) {
        guard !isRunning else { return }
        isRunning = true
        frames = 0
        resampler = nil
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.websiteDataStore = .nonPersistent()
        let controller = WKUserContentController()
        controller.add(WeakMessageHandler(self), name: Self.handlerName)
        config.userContentController = controller
        let web = WKWebView(frame: CGRect(x: 0, y: 0, width: 1, height: 1), configuration: config)
        web.isHidden = false
        web.alpha = 0.01
        web.isUserInteractionEnabled = false
        web.isAccessibilityElement = false
        web.accessibilityElementsHidden = true
        web.uiDelegate = self
        web.navigationDelegate = self
        host.addSubview(web)
        webView = web
        // getUserMedia needs a secure context; the base URL is never fetched.
        pageLoaded = false
        web.loadHTMLString(Self.page, baseURL: Self.baseURL)
        startTimer = Timer.scheduledTimer(withTimeInterval: Self.startTimeout, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.fail(.startTimeout) }
        }
        // Ping from the start: the page's dead-man runs while getUserMedia is pending too.
        pingTimer = Timer.scheduledTimer(withTimeInterval: Self.pingInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
    }

    /// Stops capture; the page flushes its last chunk, then `.stopped` follows (at most 0.5 s later).
    func stop(reason: String) {
        guard isRunning else { return }
        guard let webView, resampler != nil else { return finish(reason: reason) }
        webView.evaluateJavaScript("skStop(\(Self.jsString(reason)))", completionHandler: nil)
        Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.finish(reason: reason) }
        }
    }

    /// The view is going away right now: tear down synchronously.
    func stopNow(reason: String) {
        finish(reason: reason)
    }

    // MARK: Private

    private func began(sampleRate: Double) {
        guard isRunning, resampler == nil else { return }
        startTimer?.invalidate()
        startTimer = nil
        self.sampleRate = sampleRate > 0 ? sampleRate : 48_000
        resampler = PCMResampler(inputRate: self.sampleRate)
        lastChunk = Date()
        Self.log.notice("capture started rate=\(self.sampleRate, privacy: .public)")
        onEvent?(.started(sampleRate: self.sampleRate))
    }

    private func tick() {
        guard isRunning else { return }
        webView?.evaluateJavaScript("skPing()", completionHandler: nil)
        // Native dead-man, once audio flows (before that the start timeout decides).
        if resampler != nil, Date().timeIntervalSince(lastChunk) > Self.deadManSeconds { finish(reason: "no_audio") }
    }

    private func append(base64: String) {
        guard isRunning, resampler != nil, let data = Data(base64Encoded: base64), data.count >= 2 else { return }
        let count = data.count / 2
        var peak = 0
        data.withUnsafeBytes { raw in
            for k in 0..<count {
                peak = max(peak, abs(Int(Int16(littleEndian: raw.loadUnaligned(fromByteOffset: k * 2, as: Int16.self)))))
            }
        }
        level = Float(min(peak, Int(Int16.max))) / Float(Int16.max)
        frames += count
        lastChunk = Date()
        let out = resampler!.process(data)
        if !out.isEmpty { onAudio?(out) }
    }

    private func fail(_ failure: Failure) {
        guard isRunning else { return }
        Self.log.error("capture failed: \(String(describing: failure), privacy: .public)")
        teardown()
        onEvent?(.failed(failure))
    }

    private func finish(reason: String) {
        guard isRunning else { return }
        let seconds = Double(frames) / sampleRate
        teardown()
        Self.log.notice("capture stopped reason=\(reason, privacy: .public) seconds=\(seconds, privacy: .public)")
        onEvent?(.stopped(reason: reason, seconds: seconds))
    }

    private func teardown() {
        isRunning = false
        startTimer?.invalidate()
        pingTimer?.invalidate()
        startTimer = nil
        pingTimer = nil
        resampler = nil
        if let web = webView {
            web.evaluateJavaScript("skStop('teardown')", completionHandler: nil)
            web.configuration.userContentController.removeScriptMessageHandler(forName: Self.handlerName)
            web.stopLoading()
            web.removeFromSuperview()
        }
        webView = nil
    }

    fileprivate func receive(_ body: Any) {
        guard let msg = body as? [String: Any], let type = msg["type"] as? String else { return }
        switch type {
        case "started": began(sampleRate: (msg["rate"] as? Double) ?? 48_000)
        case "chunk": if let b64 = msg["pcm"] as? String { append(base64: b64) }
        case "stopped": finish(reason: (msg["reason"] as? String) ?? "page")
        case "error": fail(.denied((msg["name"] as? String) ?? "unknown"))
        default: break
        }
    }

    /// A JavaScript string literal for our own reason codes (letters, digits, `_` only).
    private static func jsString(_ s: String) -> String {
        "'" + s.filter { $0.isLetter || $0.isNumber || $0 == "_" } + "'"
    }

    /// Mono float → 16-bit PCM, base64, one message per ScriptProcessor buffer (4096 frames ≈ 85 ms at 48 kHz).
    private static let page = """
    <!doctype html><meta charset=utf-8><body><script>
    let ctx = null, stream = null, node = null, src = null, lastPing = Date.now(), dead = null, stopped = false;
    const post = m => window.webkit.messageHandlers.sk.postMessage(m);
    function skPing() { lastPing = Date.now(); }
    function skStop(reason) {
      if (stopped) return; stopped = true;
      if (dead) clearInterval(dead);
      try { if (node) node.disconnect(); if (src) src.disconnect(); } catch (e) {}
      if (stream) stream.getTracks().forEach(t => t.stop());
      if (ctx) ctx.close();
      post({type: 'stopped', reason: reason});
    }
    function b64(i16) {
      const u8 = new Uint8Array(i16.buffer); let s = '';
      for (let i = 0; i < u8.length; i += 0x8000) s += String.fromCharCode.apply(null, u8.subarray(i, i + 0x8000));
      return btoa(s);
    }
    (async () => {
      try {
        dead = setInterval(() => { if (Date.now() - lastPing > 3000) skStop('deadman'); }, 1000);
        stream = await navigator.mediaDevices.getUserMedia({audio: {channelCount: 1, echoCancellation: false,
          noiseSuppression: true, autoGainControl: true}});
        if (stopped) { stream.getTracks().forEach(t => t.stop()); return; }
        ctx = new AudioContext();
        src = ctx.createMediaStreamSource(stream);
        node = ctx.createScriptProcessor(4096, 1, 1);
        node.onaudioprocess = e => {
          if (stopped) return;
          const f = e.inputBuffer.getChannelData(0), out = new Int16Array(f.length);
          for (let i = 0; i < f.length; i++) { const v = Math.max(-1, Math.min(1, f[i])); out[i] = v < 0 ? v * 0x8000 : v * 0x7fff; }
          post({type: 'chunk', pcm: b64(out)});
        };
        src.connect(node); node.connect(ctx.destination);
        if (ctx.state !== 'running') await ctx.resume();
        lastPing = Date.now();
        post({type: 'started', rate: ctx.sampleRate});
      } catch (e) { post({type: 'error', name: String(e && e.name || e)}); }
    })();
    </script>
    """
}

extension WebAudioRecorder: WKUIDelegate, WKNavigationDelegate {
    /// The page asks for the microphone: grant it (the app's permission decides whether iOS allows it).
    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                 initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType,
                 decisionHandler: @escaping @MainActor @Sendable (WKPermissionDecision) -> Void) {
        let local = origin.protocol == "https" && origin.host == "localhost"
        decisionHandler(type == .microphone && local ? .grant : .deny)
    }

    /// Only the initial local page load is allowed; every other navigation (another https://localhost load,
    /// links, redirects, frames) is cancelled.
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void) {
        let url = navigationAction.request.url
        let initial = !pageLoaded && navigationAction.navigationType == .other
            && navigationAction.targetFrame?.isMainFrame == true
            && url?.absoluteString == Self.baseURL.absoluteString
        if initial { pageLoaded = true }
        decisionHandler(initial ? .allow : .cancel)
    }

    /// No new windows (window.open / target=_blank).
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        nil
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        finish(reason: "web_process_ended")
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        fail(.webView((error as NSError).domain))
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        // Cancelled navigations other than the page itself land here too; only a failed page load matters.
        if resampler == nil, (error as NSError).code != NSURLErrorCancelled { fail(.webView((error as NSError).domain)) }
    }
}

/// WKUserContentController retains its handlers; this breaks the cycle.
@MainActor
private final class WeakMessageHandler: NSObject, WKScriptMessageHandler {
    weak var target: WebAudioRecorder?
    init(_ target: WebAudioRecorder) { self.target = target }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.receive(message.body)
    }
}
