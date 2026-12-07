import Flutter
import MachO
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    MeltSecurity.shared.start()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "MeltSecurity") {
      MeltSecurity.shared.attach(messenger: registrar.messenger())
    }
  }
}

/// Screen protection and device checks (see lib/core/security/device_security.dart).
///
/// iOS has no FLAG_SECURE. Every app window is drawn inside the layer of a secure text
/// field, which the system leaves out of screenshots and recordings. On top of that:
/// - while the screen is recorded, mirrored or captured, a cover hides the app;
/// - in the app switcher, a cover hides the last screen;
/// - screenshots (which iOS only reports afterwards) and recordings go to Dart over
///   `melt/security/events` so they can be reported.
final class MeltSecurity: NSObject, FlutterStreamHandler {
  static let shared = MeltSecurity()

  private var sink: FlutterEventSink?
  private let coverTag = 0x4D45_4C54
  private var secured = Set<ObjectIdentifier>()

  func start() {
    let center = NotificationCenter.default
    center.addObserver(
      self, selector: #selector(windowBecameKey(_:)),
      name: UIWindow.didBecomeKeyNotification, object: nil)
    center.addObserver(
      self, selector: #selector(captureChanged),
      name: UIScreen.capturedDidChangeNotification, object: nil)
    center.addObserver(
      self, selector: #selector(screenshotTaken),
      name: UIApplication.userDidTakeScreenshotNotification, object: nil)
    center.addObserver(
      self, selector: #selector(willResignActive),
      name: UIApplication.willResignActiveNotification, object: nil)
    center.addObserver(
      self, selector: #selector(didBecomeActive),
      name: UIApplication.didBecomeActiveNotification, object: nil)
  }

  func attach(messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: "melt/security", binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        if call.method == "integrity" {
          result(DeviceChecks.integrity())
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
    FlutterEventChannel(name: "melt/security/events", binaryMessenger: messenger)
      .setStreamHandler(self)
  }

  // MARK: FlutterStreamHandler

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink)
    -> FlutterError?
  {
    sink = events
    if UIScreen.main.isCaptured { events("recording_started") }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    sink = nil
    return nil
  }

  // MARK: Windows

  private var windows: [UIWindow] {
    UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
  }

  @objc private func windowBecameKey(_ note: Notification) {
    guard let window = note.object as? UIWindow else { return }
    secure(window)
    if UIScreen.main.isCaptured { cover(window) }
  }

  /// Moves the window's layer inside a secure text field's layer: captures leave it out.
  private func secure(_ window: UIWindow) {
    let id = ObjectIdentifier(window)
    guard !secured.contains(id) else { return }
    secured.insert(id)
    let field = UITextField()
    field.isSecureTextEntry = true
    field.isUserInteractionEnabled = false
    field.translatesAutoresizingMaskIntoConstraints = false
    window.addSubview(field)
    field.centerYAnchor.constraint(equalTo: window.centerYAnchor).isActive = true
    field.centerXAnchor.constraint(equalTo: window.centerXAnchor).isActive = true
    window.layer.superlayer?.addSublayer(field.layer)
    if #available(iOS 17.0, *) {
      field.layer.sublayers?.last?.addSublayer(window.layer)
    } else {
      field.layer.sublayers?.first?.addSublayer(window.layer)
    }
  }

  private func cover(_ window: UIWindow) {
    guard window.viewWithTag(coverTag) == nil else { return }
    let cover = UIVisualEffectView(effect: UIBlurEffect(style: .systemThickMaterialDark))
    cover.tag = coverTag
    cover.frame = window.bounds
    cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    window.addSubview(cover)
  }

  private func uncover() {
    for window in windows { window.viewWithTag(coverTag)?.removeFromSuperview() }
  }

  // MARK: Events

  @objc private func captureChanged() {
    if UIScreen.main.isCaptured {
      windows.forEach(cover)
      sink?("recording_started")
    } else {
      uncover()
      sink?("recording_stopped")
    }
  }

  @objc private func screenshotTaken() {
    sink?("screenshot")
  }

  @objc private func willResignActive() {
    windows.forEach(cover)
  }

  @objc private func didBecomeActive() {
    if !UIScreen.main.isCaptured { uncover() }
  }
}

/// Heuristics, like the Android side. Production should add App Attest, verified by the
/// server.
enum DeviceChecks {
  static func integrity() -> [String: Bool] {
    [
      "emulator": isSimulator(),
      "compromised": isJailbroken(),
      "debugger": isDebugged(),
      "hooked": isHooked(),
    ]
  }

  static func isSimulator() -> Bool {
    #if targetEnvironment(simulator)
      return true
    #else
      return false
    #endif
  }

  static func isJailbroken() -> Bool {
    #if targetEnvironment(simulator)
      return false
    #else
      let paths = [
        "/Applications/Cydia.app",
        "/Applications/Sileo.app",
        "/Library/MobileSubstrate/MobileSubstrate.dylib",
        "/bin/bash",
        "/usr/sbin/sshd",
        "/usr/bin/ssh",
        "/etc/apt",
        "/private/var/lib/apt/",
        "/var/jb",
        "/private/var/jb",
      ]
      if paths.contains(where: { FileManager.default.fileExists(atPath: $0) }) { return true }
      // A sandboxed app cannot write outside its container.
      let probe = "/private/melt-\(UUID().uuidString)"
      do {
        try "x".write(toFile: probe, atomically: true, encoding: .utf8)
        try? FileManager.default.removeItem(atPath: probe)
        return true
      } catch {
        return false
      }
    #endif
  }

  static func isDebugged() -> Bool {
    var info = kinfo_proc()
    var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()]
    var size = MemoryLayout<kinfo_proc>.stride
    let rc = sysctl(&mib, UInt32(mib.count), &info, &size, nil, 0)
    return rc == 0 && (info.kp_proc.p_flag & P_TRACED) != 0
  }

  static func isHooked() -> Bool {
    let markers = [
      "frida", "cynject", "libcycript", "substrate", "substitute", "tweakinject", "libhooker",
    ]
    for i in 0..<_dyld_image_count() {
      guard let name = _dyld_get_image_name(i) else { continue }
      let image = String(cString: name).lowercased()
      if markers.contains(where: { image.contains($0) }) { return true }
    }
    return false
  }
}
