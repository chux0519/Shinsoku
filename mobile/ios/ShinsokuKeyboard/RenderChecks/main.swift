import UIKit

// kb-inline-01 K5a: host-rendered evidence of the keyboard UI (tier A). Builds the real KeyboardViewController for Mac
// Catalyst with SHINSOKU_HOST_RENDER, puts it into each K5a scene and writes PNGs (no simulator, no host app, no
// recorder or provider). Not part of any Xcode target. Run: mobile/ios/ShinsokuKeyboard/RenderChecks/run.sh <out dir>

// K5b: SHINSOKU_RENDER_LANG=<lang> renders with that language's strings (run.sh writes <lang>.lproj next to the
// binary from Localizable.xcstrings). Must be set before the first localized lookup.
let renderLang = ProcessInfo.processInfo.environment["SHINSOKU_RENDER_LANG"] ?? "en"
UserDefaults.standard.set([renderLang], forKey: "AppleLanguages")

/// K5b: one-line labels whose text does not fit (UILabel would draw "…"), after any font shrinking they allow.
func truncatedLabels(_ root: UIView) -> [String] {
    var found: [String] = []
    func visible(_ v: UIView) -> Bool {
        var view: UIView? = v
        while let current = view {
            if current.isHidden || current.alpha < 0.01 { return false }
            view = current.superview
        }
        return true
    }
    func walk(_ v: UIView) {
        if let label = v as? UILabel, label.numberOfLines == 1, let text = label.text, !text.isEmpty, visible(label),
           label.bounds.width > 0 {
            let font = label.font ?? UIFont.systemFont(ofSize: 15)
            var needed = (text as NSString).size(withAttributes: [.font: font]).width
            if label.adjustsFontSizeToFitWidth { needed *= label.minimumScaleFactor }
            if needed > label.bounds.width + 1 {
                found.append("\"\(text)\" needs \(Int(needed)) pt, has \(Int(label.bounds.width))")
            }
        }
        v.subviews.forEach(walk)
    }
    walk(root)
    return found
}
var truncations: [String] = []

/// polish-01: the status text hidden to make room for the chip (`fitStatusText`) — the user sees only the chip. Counts
/// like a truncation: every status must fit next to the chip it gets (review rule R12).
func hiddenStatus(_ root: UIView) -> String? {
    func find(_ v: UIView) -> UILabel? {
        if let label = v as? UILabel, label.accessibilityIdentifier == "kb.status" { return label }
        for sub in v.subviews { if let hit = find(sub) { return hit } }
        return nil
    }
    guard let label = find(root), let text = label.text, !text.isEmpty, label.alpha < 0.01 else { return nil }
    var view = label.superview
    while let current = view { if current.isHidden || current.alpha < 0.01 { return nil }; view = current.superview }
    return "status \"\(text)\" hidden behind the chip (\(Int(label.bounds.width)) pt)"
}

/// Renders [vc] (already in its scene) to a PNG: layout, colours re-resolved without a window (see below).
func snapshot(_ vc: KeyboardViewController, style: UIUserInterfaceStyle, scale: CGFloat) -> UIImage {
    vc.view.setNeedsLayout()
    vc.view.layoutIfNeeded()
    func retrait(_ v: UIView) {
        v.overrideUserInterfaceStyle = style
        v.traitCollectionDidChange(nil)
        v.subviews.forEach(retrait)
    }
    retrait(vc.view)
    let format = UIGraphicsImageRendererFormat()
    format.scale = scale
    return UIGraphicsImageRenderer(bounds: vc.view.bounds, format: format).image { ctx in
        vc.view.layer.render(in: ctx.cgContext)
    }
}

// store-110 S1: SHINSOKU_RENDER_STORE=<spec.json> renders the App Store keyboard scenes (written by
// mobile/test/host_review/store_test.dart, run by tool/store_shots.sh) and exits. Spec:
//   {"width": 440, "height": 226, "scale": 3, "themes": ["light"],
//    "scenes": [{"scene": "listening"|"tray", "out": "<png path without -<theme>.png>", "profiles": [names],
//                "committed": "...", "pending": "...", "seconds": 7}]}
struct StoreSpec: Decodable {
    struct Scene: Decodable {
        let scene: String
        let out: String
        let profiles: [String]
        let committed: String
        let pending: String
        let seconds: Int
    }
    let width: Double
    let height: Double
    let scale: Double
    let themes: [String]
    let scenes: [Scene]
}
if let specPath = ProcessInfo.processInfo.environment["SHINSOKU_RENDER_STORE"] {
    let spec = try! JSONDecoder().decode(StoreSpec.self, from: Data(contentsOf: URL(fileURLWithPath: specPath)))
    var problems: [String] = []
    for theme in spec.themes {
        let style: UIUserInterfaceStyle = theme == "dark" ? .dark : .light
        KeyboardTheme.forcedStyle = style
        let traits = UITraitCollection(traitsFrom: [
            UITraitCollection(userInterfaceStyle: style),
            UITraitCollection(verticalSizeClass: .regular),
            UITraitCollection(displayScale: spec.scale),
        ])
        traits.performAsCurrent {
            for scene in spec.scenes {
                let vc = KeyboardViewController()
                vc.overrideUserInterfaceStyle = style
                vc.view.overrideUserInterfaceStyle = style
                vc.view.frame = CGRect(x: 0, y: 0, width: spec.width, height: spec.height)
                vc.sceneCompact = false
                vc.renderStoreScene(scene.scene, profileNames: scene.profiles, committed: scene.committed,
                                    pending: scene.pending, seconds: scene.seconds)
                vc.view.layoutIfNeeded()
                // Again after layout: the pane fits its text to the laid-out size.
                vc.renderStoreScene(scene.scene, profileNames: scene.profiles, committed: scene.committed,
                                    pending: scene.pending, seconds: scene.seconds)
                let image = snapshot(vc, style: style, scale: spec.scale)
                for t in truncatedLabels(vc.view) + [hiddenStatus(vc.view)].compactMap({ $0 }) {
                    problems.append("\(renderLang) store \(scene.scene) \(theme): \(t)")
                }
                let file = URL(fileURLWithPath: "\(scene.out)-\(theme).png")
                try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(),
                                                         withIntermediateDirectories: true)
                try! image.pngData()!.write(to: file)
            }
        }
    }
    print("RenderChecks store [\(renderLang)]: \(spec.scenes.count * spec.themes.count) image(s); "
          + "\(problems.count) truncated label(s)")
    problems.forEach { print("  TRUNCATED \($0)") }
    exit(problems.isEmpty ? 0 : 3)
}

/// SHINSOKU_RENDER_SCENES=a,b renders only those scenes.
let only = Set((ProcessInfo.processInfo.environment["SHINSOKU_RENDER_SCENES"] ?? "").split(separator: ",").map(String.init))
let out = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "build/k5a-render")
try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
let scenes = ["idle", "listening", "listening-long", "polishing", "inserted", "as-said", "polish-failed", "polish-model-unavailable", "polish-not-here",
              "polish-endpoint", "undone",
              "review",
              // K5b
              "tray-pick", "tray-rule", "tray-many", "tray-redo", "redoing", "replaced", "path-no-key",
              "path-kill-switch", "path-offline-ondevice", "path-offline-saves", "listening-ondevice",
              "held-connection", "held-key", "held-offline", "retrying"]
    .filter { only.isEmpty || only.contains($0) }
// iPhone 17 portrait (402 pt, 226 keyboard), iPhone landscape (874 − 2 × 62 safe area, 176), iPhone Duo folded
// outer (466 pt wide, 226).
// duo-110: each canvas also carries its device screen; iOS reports needsInputModeSwitchKey = false on all of them
// (Face ID iPhones and iPhone Duo alike), so the globe must show exactly on the Duo canvases (KeyboardGlobeRule).
let canvases: [(name: String, size: CGSize, screen: CGSize, globe: Bool)] = [
    ("iphone", CGSize(width: 402, height: 226), CGSize(width: 402, height: 874), false),
    ("iphone-landscape", CGSize(width: 750, height: 176), CGSize(width: 874, height: 402), false),
    ("duo-outer", CGSize(width: 466, height: 226), CGSize(width: 466, height: 678), true),
    // K5b: iPhone Duo unfolded, portrait (669 pt) and landscape (951 pt, 176).
    ("duo-inner", CGSize(width: 669, height: 226), CGSize(width: 669, height: 951), true),
    ("duo-inner-landscape", CGSize(width: 951, height: 176), CGSize(width: 951, height: 669), true),
]
/// duo-110: the globe key (kb.globe) is on screen (not hidden, inside the keyboard, at least 44 pt wide).
func globeVisible(_ root: UIView) -> Bool {
    func find(_ v: UIView) -> UIView? {
        if v.accessibilityIdentifier == "kb.globe" { return v }
        for sub in v.subviews { if let hit = find(sub) { return hit } }
        return nil
    }
    guard let globe = find(root) else { return false }
    var view: UIView? = globe
    while let current = view { if current.isHidden || current.alpha < 0.01 { return false }; view = current.superview }
    let frame = globe.convert(globe.bounds, to: root)
    return frame.width >= 44 && root.bounds.contains(frame)
}
var globeProblems: [String] = []
var written = 0
for style in [UIUserInterfaceStyle.dark, .light] {
    let traits = UITraitCollection(traitsFrom: [
        UITraitCollection(userInterfaceStyle: style),
        UITraitCollection(verticalSizeClass: .regular),
        UITraitCollection(displayScale: 2),
    ])
    KeyboardTheme.forcedStyle = style
    traits.performAsCurrent {
        for canvas in canvases {
            for scene in scenes {
                let vc = KeyboardViewController()
                vc.overrideUserInterfaceStyle = style
                vc.view.overrideUserInterfaceStyle = style
                vc.view.frame = CGRect(origin: .zero, size: canvas.size)
                vc.sceneCompact = canvas.size.height < 200 // landscape: compact height
                vc.sceneScreen = canvas.screen
                vc.sceneNeedsSwitchKey = false
                vc.renderScene(scene)
                vc.view.setNeedsLayout()
                vc.view.layoutIfNeeded()
                vc.renderScene(scene) // again after layout: the pane fits its text to the laid-out size
                vc.view.layoutIfNeeded()
                // Without a window UIKit doesn't deliver trait changes: let every view re-resolve its colours.
                func retrait(_ v: UIView) {
                    v.overrideUserInterfaceStyle = style
                    v.traitCollectionDidChange(nil)
                    v.subviews.forEach(retrait)
                }
                retrait(vc.view)
                let format = UIGraphicsImageRendererFormat()
                format.scale = 2
                let image = UIGraphicsImageRenderer(bounds: vc.view.bounds, format: format).image { ctx in
                    vc.view.layer.render(in: ctx.cgContext)
                }
                // As said / review / replaced: the chip ("Back to …", "What I said") says what the status says; the
                // status may yield to it. Any other status (a warning above all) must stay readable.
                let hidden = ["as-said", "review", "replaced"].contains(scene) ? nil : hiddenStatus(vc.view)
                for t in truncatedLabels(vc.view) + [hidden].compactMap({ $0 }) {
                    truncations.append("\(renderLang) \(canvas.name) \(scene) \(style == .dark ? "dark" : "light"): \(t)")
                }
                if globeVisible(vc.view) != canvas.globe {
                    globeProblems.append("\(canvas.name) \(scene) \(style == .dark ? "dark" : "light"): globe "
                                         + (canvas.globe ? "missing (no way to switch keyboards)" : "shown twice"))
                }
                let file = out.appendingPathComponent("\(canvas.name)-\(scene)-\(style == .dark ? "dark" : "light").png")
                try! image.pngData()!.write(to: file)
                written += 1
            }
        }
    }
}
print("RenderChecks [\(renderLang)]: wrote \(written) images to \(out.path); \(truncations.count) truncated label(s)")
truncations.forEach { print("  TRUNCATED \($0)") }
print("RenderChecks [\(renderLang)]: globe on Duo canvases only — \(globeProblems.count) problem(s)")
globeProblems.forEach { print("  GLOBE \($0)") }
if !globeProblems.isEmpty { exit(4) }
