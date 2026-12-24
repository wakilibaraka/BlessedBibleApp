import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, AVSpeechSynthesizerDelegate {
  private let speech = AVSpeechSynthesizer()
  private var activeSpeech: (String, AVSpeechUtterance, FlutterResult)?

  private func stopSpeech() {
    let result = activeSpeech?.2
    activeSpeech = nil
    speech.stopSpeaking(at: .immediate)
    result?(nil)
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
    DispatchQueue.main.async { [weak self] in
      guard let self = self, let current = self.activeSpeech, current.1 === utterance else { return }
      self.activeSpeech = nil
      current.2(nil)
    }
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
    speechSynthesizer(synthesizer, didFinish: utterance)
  }

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    speech.delegate = self
    FlutterMethodChannel(name: "blessed/commentary_speech",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { [weak self] call, result in
      guard let self = self else { result(FlutterMethodNotImplemented); return }
      switch call.method {
      case "stop":
        if let current = self.activeSpeech, current.0 == call.arguments as? String {
          self.stopSpeech()
        }
        result(nil)
      case "speak":
        guard let args = call.arguments as? [String: String], let id = args["id"],
              let text = args["text"], !text.isEmpty else {
          result(FlutterError(code: "invalid_text", message: nil, details: nil)); return
        }
        self.stopSpeech()
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en")
        self.activeSpeech = (id, utterance, result)
        self.speech.speak(utterance)
      default: result(FlutterMethodNotImplemented)
      }
    }
    let channel = FlutterMethodChannel(
      name: "com.baraka.bibleapp/timezone",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      if call.method == "getLocalTimezone" {
        result(TimeZone.current.identifier)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
