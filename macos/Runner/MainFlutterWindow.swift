import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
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
  }
}
