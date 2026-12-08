import Foundation
import Speech
@main struct M { static func main() async {
  let sup = await SpeechTranscriber.supportedLocales.map { $0.identifier(.bcp47) }
  let inst = await SpeechTranscriber.installedLocales.map { $0.identifier(.bcp47) }
  print("SpeechTranscriber supported zh/yue:", sup.filter { $0.hasPrefix("zh") || $0.hasPrefix("yue") }.sorted())
  print("SpeechTranscriber installed:", inst.sorted())
  let dsup = await DictationTranscriber.supportedLocales.map { $0.identifier(.bcp47) }
  print("DictationTranscriber supported zh/yue:", dsup.filter { $0.hasPrefix("zh") || $0.hasPrefix("yue") }.sorted())
  for id in ["zh-TW","zh-HK","yue-CN","zh-CN","zh-Hant-TW"] {
    let l = Locale(identifier: id)
    let eq = await SpeechTranscriber.supportedLocale(equivalentTo: l)
    let t = SpeechTranscriber(locale: l, preset: .transcription)
    let st = await AssetInventory.status(forModules: [t])
    print(id, "equivalent:", eq?.identifier(.bcp47) ?? "nil", "status:", st)
  }
  let old = SFSpeechRecognizer.supportedLocales().map { $0.identifier }.filter { $0.hasPrefix("zh") || $0.hasPrefix("yue") }.sorted()
  print("SFSpeechRecognizer zh/yue:", old)
  for id in ["zh-TW","zh-HK","yue-CN"] { let r = SFSpeechRecognizer(locale: Locale(identifier: id)); print(id, "onDevice:", r?.supportsOnDeviceRecognition ?? false) }
}}
