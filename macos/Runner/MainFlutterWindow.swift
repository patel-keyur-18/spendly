import Cocoa
import FlutterMacOS

/// The app's window. It has no title bar of its own: the page runs to the top
/// edge, and the close, minimise and zoom buttons sit inside the sidebar.
class MainFlutterWindow: NSWindow {
  /// Smallest size every page still fits in.
  private static let smallest = NSSize(width: 1040, height: 640)

  /// The size it was drawn at, used the first time it opens.
  private static let usual = NSSize(width: 1280, height: 820)

  /// Where the three buttons go, from the window's top left. Matches the space
  /// the sidebar keeps free (`macos_sidebar.dart`), which is narrower folded.
  private static let buttonTop: CGFloat = 29
  private static let buttonLeft: (open: CGFloat, folded: CGFloat) = (29, 19)
  private static let buttonStep: CGFloat = 20
  private var folded = false

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController

    self.styleMask.insert(.fullSizeContentView)
    self.titlebarAppearsTransparent = true
    self.titleVisibility = .hidden
    self.title = "Spendly"

    self.minSize = MainFlutterWindow.smallest
    self.setContentSize(MainFlutterWindow.usual)
    self.center()
    // Opens where it was left, at the size it was left at.
    self.setFrameUsingName("SpendlyWindow")
    self.setFrameAutosaveName("SpendlyWindow")
    keepLargeEnough()

    RegisterGeneratedPlugins(registry: flutterViewController)
    listen(on: flutterViewController.engine.binaryMessenger)
    placeButtonsWhenNeeded()

    super.awakeFromNib()
  }

  /// `minSize` only holds back resizing by hand. A frame that was saved, or
  /// that macOS restores, can still be smaller.
  private func keepLargeEnough() {
    let least = MainFlutterWindow.smallest
    guard frame.width < least.width || frame.height < least.height else { return }
    var larger = frame
    larger.size.width = max(frame.width, least.width)
    larger.size.height = max(frame.height, least.height)
    setFrame(larger, display: true)
  }

  /// What the page asks of its window (see `macos_window.dart`).
  private func listen(on messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "spendly/window", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return result(nil) }
      switch call.method {
      case "drag":
        if let event = NSApp.currentEvent, !self.styleMask.contains(.fullScreen) {
          self.performDrag(with: event)
        }
        result(nil)
      case "folded":
        self.folded = call.arguments as? Bool ?? false
        self.placeButtons()
        result(nil)
      case "doubleClick":
        // System Settings, Desktop & Dock: what a double click on a title
        // bar does.
        switch UserDefaults.standard.string(forKey: "AppleActionOnDoubleClick") {
        case "Minimize": self.performMiniaturize(nil)
        case "None": break
        default: self.performZoom(nil)
        }
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  // MARK: - The three buttons

  /// macOS puts them back in its own place whenever it lays the window out, so
  /// they are moved again after each of these.
  private func placeButtonsWhenNeeded() {
    placeButtons()
    let names: [NSNotification.Name] = [
      NSWindow.didResizeNotification,
      NSWindow.didExitFullScreenNotification,
      NSWindow.didBecomeKeyNotification,
      NSWindow.didResignKeyNotification,
      NSWindow.didChangeBackingPropertiesNotification,
    ]
    for name in names {
      NotificationCenter.default.addObserver(
        self, selector: #selector(placeButtons), name: name, object: self)
    }
  }

  @objc private func placeButtons() {
    // Full screen keeps them in a bar of its own.
    guard !styleMask.contains(.fullScreen),
      let close = standardWindowButton(.closeButton),
      let minimise = standardWindowButton(.miniaturizeButton),
      let zoom = standardWindowButton(.zoomButton),
      let bar = close.superview?.superview
    else { return }

    let size = close.frame.height
    let top = MainFlutterWindow.buttonTop
    let left =
      folded ? MainFlutterWindow.buttonLeft.folded : MainFlutterWindow.buttonLeft.open
    // The strip that holds them has to be tall enough to reach down to them,
    // or they can be seen but not clicked.
    let height = top + size + 6
    bar.frame = NSRect(x: 0, y: frame.height - height, width: frame.width, height: height)
    for (index, button) in [close, minimise, zoom].enumerated() {
      button.setFrameOrigin(
        NSPoint(
          x: left + CGFloat(index) * MainFlutterWindow.buttonStep,
          y: height - top - size))
    }
  }
}
