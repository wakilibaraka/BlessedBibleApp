import AVFoundation
import Cocoa
import FlutterMacOS

private final class CommentarySpeech: NSObject, AVSpeechSynthesizerDelegate {
  private let synthesizer = AVSpeechSynthesizer()
  private var active: (String, AVSpeechUtterance, FlutterResult)?

  func register(_ messenger: FlutterBinaryMessenger) {
    synthesizer.delegate = self
    FlutterMethodChannel(name: "blessed/commentary_speech", binaryMessenger: messenger)
      .setMethodCallHandler { [weak self] call, result in
        guard let self = self else { result(FlutterMethodNotImplemented); return }
        switch call.method {
        case "stop":
          if let current = self.active, current.0 == call.arguments as? String {
            self.stop()
          }
          result(nil)
        case "speak":
          guard let args = call.arguments as? [String: String], let id = args["id"],
                let text = args["text"], !text.isEmpty else {
            result(FlutterError(code: "invalid_text", message: nil, details: nil)); return
          }
          self.stop()
          let utterance = AVSpeechUtterance(string: text)
          utterance.voice = AVSpeechSynthesisVoice(language: "en")
          self.active = (id, utterance, result)
          self.synthesizer.speak(utterance)
        default: result(FlutterMethodNotImplemented)
        }
      }
  }

  private func stop() {
    let result = active?.2
    active = nil
    synthesizer.stopSpeaking(at: .immediate)
    result?(nil)
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
    DispatchQueue.main.async { [weak self] in
      guard let self = self, let current = self.active, current.1 === utterance else { return }
      self.active = nil
      current.2(nil)
    }
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
    speechSynthesizer(synthesizer, didFinish: utterance)
  }
}

class MainFlutterWindow: NSWindow {
  /// Window state to put back when presentation mode ends.
  private var savedFrame: NSRect?
  private var savedMask: NSWindow.StyleMask?
  private var presented = false
  private var focusWatch: Timer?
  private var keyFallback: Any?
  private let commentarySpeech = CommentarySpeech()

  /// A borderless window still has to take key events, or a presentation
  /// remote's arrow keys never reach the projector.
  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { true }

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()

    // Open large enough for a full reading page on a laptop and for the
    // projector view on an external display, without resizing first.
    self.setContentSize(NSSize(width: 1280, height: 860))
    self.minSize = NSSize(width: 640, height: 560)
    self.center()

    // Projector: the Dart side asks for a chrome-free window that fills the
    // display. NSWindow.toggleFullScreen moves the window to a separate Space
    // and can be refused, so presentation mode is set here by hand: a
    // borderless window (the only kind macOS lets cover the menu bar), with
    // the menu bar and Dock auto-hidden.
    // Activating the app can hand first responder back to the window itself,
    // which leaves Flutter without a view to route keys to and the projector's
    // remote dead until the next click. Claim it again on every activation.
    NotificationCenter.default.addObserver(
      forName: NSWindow.didBecomeKeyNotification, object: self, queue: .main
    ) { [weak self] _ in self?.claimFirstResponder() }
    // Activation is the other moment AppKit can hand the responder back to the
    // window, which leaves a presentation remote with nowhere to send keys.
    NotificationCenter.default.addObserver(
      forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
    ) { [weak self] _ in self?.claimFirstResponder() }
    // A projector plugged in or unplugged mid-service must not leave the verse
    // on the wrong display, or on a screen that no longer exists.
    NotificationCenter.default.addObserver(
      forName: NSApplication.didChangeScreenParametersNotification,
      object: nil, queue: .main
    ) { [weak self] _ in
      guard let self = self, self.presented else { return }
      self.fillDisplay()
      self.raiseAboveSystemChrome()
    }

    commentarySpeech.register(flutterViewController.engine.binaryMessenger)
    let windowChannel = FlutterMethodChannel(
      name: "blessed/window",
      binaryMessenger: flutterViewController.engine.binaryMessenger)
    windowChannel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(FlutterError(code: "no_window", message: nil, details: nil))
        return
      }
      switch call.method {
      case "setFullScreen":
        let wanted = (call.arguments as? [String: Any])?["value"] as? Bool ?? false
        self.setPresentation(wanted)
        result(nil)
      case "isFullScreen":
        result(self.presented)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// AppKit keeps titled windows below the menu bar; presentation mode needs
  /// the whole display.
  override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
    presented ? frameRect : super.constrainFrameRect(frameRect, to: screen)
  }

  private func setPresentation(_ wanted: Bool) {
    guard wanted != presented else { return }

    if wanted {
      // A window left in a fullscreen Space by an earlier run is already
      // chrome-free and covers the display; AppKit refuses mask changes there.
      if styleMask.contains(.fullScreen) {
        presented = true
        NSApp.presentationOptions = [.autoHideDock, .autoHideMenuBar]
        raiseAboveSystemChrome()
        return
      }

      savedFrame = self.frame
      savedMask = self.styleMask
      presented = true

      // `.borderless` is the empty mask: drop the chrome, keep nothing else.
      self.styleMask = []
      self.isMovable = false
      // The menu bar and Dock slide away, leaving only the verse on screen.
      NSApp.presentationOptions = [.autoHideDock, .autoHideMenuBar]
      // Hiding the menu bar and Dock is not enough on its own: they stay in
      // front of a normal-level window, and so do notification banners. A
      // projector must show scripture and nothing else.
      raiseAboveSystemChrome()
      fillDisplay()

      // The menu bar and the Dock slide away asynchronously. Until they have
      // gone, AppKit still keeps a window below the menu bar, which is how a
      // second trip through presentation mode used to end a bar short of the
      // top of the display. Re-apply the display frame once it has settled,
      // without animation so the projector snaps rather than grows.
      DispatchQueue.main.async { [weak self] in self?.fillDisplay() }
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
        self?.fillDisplay()
      }
      takeKeyboardFocus()
      startFocusWatch()
      startKeyFallback()
    } else {
      presented = false
      focusWatch?.invalidate()
      focusWatch = nil
      if let monitor = keyFallback {
        NSEvent.removeMonitor(monitor)
        keyFallback = nil
      }
      NSApp.presentationOptions = []
      self.level = .normal
      if styleMask.contains(.fullScreen) {
        toggleFullScreen(nil)
      }
      if let mask = savedMask, !mask.contains(.fullScreen) {
        self.styleMask = mask
      } else {
        self.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
      }
      self.isMovable = true
      let frame = savedFrame
      savedFrame = nil
      savedMask = nil
      if let frame = frame {
        self.setFrame(frame, display: true)
        // Restoring the chrome lets AppKit constrain the window again; put the
        // saved frame back once the menu bar has returned.
        DispatchQueue.main.async { [weak self] in
          guard let self = self, !self.presented else { return }
          self.setFrame(frame, display: true)
        }
      }
      takeKeyboardFocus()
    }
  }

  /// While presenting, keep the window key and the Flutter view first
  /// responder. Both can silently drift during a service — a notification, a
  /// Space switch, a display waking up — and a projector that has quietly
  /// stopped hearing the remote is worse than one that is obviously off.
  /// Only acts while this app is active, so it never steals focus from the
  /// operator's other apps.
  private func startFocusWatch() {
    focusWatch?.invalidate()
    focusWatch = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) {
      [weak self] _ in
      guard let self = self, self.presented else { return }
      if !NSApp.isActive {
        NSApp.activate(ignoringOtherApps: true)
      }
      if !self.isKeyWindow {
        self.makeKeyAndOrderFront(nil)
      }
      self.claimFirstResponder()
    }
  }

  /// Hand key events straight to Flutter when AppKit has taken the view out of
  /// first responder (a screenshot, a notification, a Space switch). Without
  /// this the next click restores the keyboard — and also advances the verse,
  /// which is not what pressing a remote should cost.
  private func startKeyFallback() {
    guard keyFallback == nil else { return }
    keyFallback = NSEvent.addLocalMonitorForEvents(
      matching: [.keyDown, .keyUp]
    ) { [weak self] event in
      guard let self = self, self.presented else { return event }
      guard let view = self.contentViewController?.view else { return event }
      if self.firstResponder === view { return event }
      self.makeFirstResponder(view)
      if event.type == .keyDown {
        view.keyDown(with: event)
      } else {
        view.keyUp(with: event)
      }
      return nil
    }
  }

  /// Put the projector over the menu bar, the Dock and notification banners.
  private func raiseAboveSystemChrome() {
    self.level = NSWindow.Level(
      rawValue: Int(CGWindowLevelForKey(.screenSaverWindow)))
  }

  /// Cover the whole display, menu bar and Dock included.
  private func fillDisplay() {
    guard presented else { return }
    guard let target = presentationScreen() else { return }
    self.setFrame(target.frame, display: true)
  }

  /// The display the verse belongs on.
  ///
  /// A church Mac is usually a laptop with the projector plugged in: the
  /// window is on the laptop, but the verse has to appear on the projector
  /// without the operator dragging anything. So an extra display wins over
  /// the built-in one; a single display presents where it is.
  private func presentationScreen() -> NSScreen? {
    let screens = NSScreen.screens
    guard screens.count > 1 else {
      return self.screen ?? NSScreen.main ?? screens.first
    }
    if let current = self.screen, !isBuiltInScreen(current) {
      return current
    }
    if let projector = screens.first(where: { !isBuiltInScreen($0) }) {
      return projector
    }
    return self.screen ?? NSScreen.main ?? screens.first
  }

  /// The laptop panel, as opposed to anything plugged in. Keyed off the
  /// display itself rather than the menu bar, so a projector set as the main
  /// display still counts as the projector.
  private func isBuiltInScreen(_ screen: NSScreen) -> Bool {
    guard
      let number = screen.deviceDescription[
        NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
    else { return false }
    return CGDisplayIsBuiltin(CGDirectDisplayID(number.uint32Value)) != 0
  }

  /// Changing the style mask can leave the window without key status, and a
  /// window that is not key never passes a presentation remote's keys on to
  /// Flutter.
  private func takeKeyboardFocus() {
    NSApp.activate(ignoringOtherApps: true)
    self.makeKeyAndOrderFront(nil)
    claimFirstResponder()
    // Neither the view nor the key status is guaranteed the instant the window
    // changes shape or level: retry once the run loop has settled, so a
    // projector launched straight into a verse takes keys without a click.
    DispatchQueue.main.async { [weak self] in self?.claimFirstResponder() }
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
      self?.claimFirstResponder()
    }
  }

  /// Hand key events to Flutter, which only sees them while its view is the
  /// window's first responder.
  private func claimFirstResponder() {
    guard let view = self.contentViewController?.view else { return }
    if self.firstResponder === view { return }
    self.makeFirstResponder(view)
  }
}
