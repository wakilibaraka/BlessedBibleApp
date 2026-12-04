import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  /// Window state to put back when presentation mode ends.
  private var savedFrame: NSRect?
  private var savedMask: NSWindow.StyleMask?
  private var presented = false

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

      if let target = self.screen ?? NSScreen.main ?? NSScreen.screens.first {
        self.setFrame(target.frame, display: true, animate: true)
      }
      takeKeyboardFocus()
    } else {
      presented = false
      NSApp.presentationOptions = []
      if styleMask.contains(.fullScreen) {
        toggleFullScreen(nil)
      }
      if let mask = savedMask, !mask.contains(.fullScreen) {
        self.styleMask = mask
      } else {
        self.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
      }
      self.isMovable = true
      if let frame = savedFrame {
        self.setFrame(frame, display: true, animate: true)
      }
      savedFrame = nil
      savedMask = nil
      takeKeyboardFocus()
    }
  }

  /// Changing the style mask can leave the window without key status, and a
  /// window that is not key never passes a presentation remote's keys on to
  /// Flutter.
  private func takeKeyboardFocus() {
    NSApp.activate(ignoringOtherApps: true)
    self.makeKeyAndOrderFront(nil)
    if let view = self.contentViewController?.view {
      self.makeFirstResponder(view)
    }
  }
}
