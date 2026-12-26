import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, FlutterStreamHandler {
  private static let methodChannelName = "ar.brusan.moodtone/native"
  private static let eventChannelName = "ar.brusan.moodtone/events"
  private static let maxImportBytes = 512 * 1024

  private var channelsRegistered = false
  private var methodChannel: FlutterMethodChannel?
  private var eventChannel: FlutterEventChannel?
  private var eventSink: FlutterEventSink?
  private var initialEvent: [String: String]?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let launchURL = launchOptions?[.url] as? URL {
      _ = handleIncomingURL(launchURL)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    registerChannels(with: engineBridge.applicationRegistrar.messenger())
  }

  private func registerChannels(with messenger: FlutterBinaryMessenger) {
    guard !channelsRegistered else { return }
    channelsRegistered = true

    let method = FlutterMethodChannel(name: Self.methodChannelName, binaryMessenger: messenger)
    method.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(nil)
        return
      }
      switch call.method {
      case "getInitialIntent":
        let pending = self.initialEvent
        self.initialEvent = nil
        result(pending)
      case "updateWidget":
        // Home screen widgets are Android-specific; return gracefully on iOS.
        result(nil)
      case "requestPinWidget":
        result(false)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.methodChannel = method

    let events = FlutterEventChannel(name: Self.eventChannelName, binaryMessenger: messenger)
    events.setStreamHandler(self)
    self.eventChannel = events
  }

  // MARK: - FlutterStreamHandler

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    self.eventSink = events
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    self.eventSink = nil
    return nil
  }

  // MARK: - Legacy UIApplicationDelegate URL / Universal Link handlers

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    if handleIncomingURL(url) {
      return true
    }
    return super.application(app, open: url, options: options)
  }

  override func application(
    _ application: UIApplication,
    continue userActivity: NSUserActivity,
    restorationHandler: @escaping ([UIUserActivityRestoring]?) -> Void
  ) -> Bool {
    if handleUserActivity(userActivity) {
      return true
    }
    return super.application(
      application,
      continue: userActivity,
      restorationHandler: restorationHandler
    )
  }

  // MARK: - Shared Incoming Intent Handling (also called from SceneDelegate)

  @discardableResult
  func handleUserActivity(_ userActivity: NSUserActivity) -> Bool {
    guard userActivity.activityType == NSUserActivityTypeBrowsingWeb,
          let url = userActivity.webpageURL else {
      return false
    }
    return handleIncomingURL(url)
  }

  @discardableResult
  func handleIncomingURL(_ url: URL) -> Bool {
    if url.isFileURL {
      return handleIncomingFileURL(url)
    }

    guard let scheme = url.scheme?.lowercased() else {
      return false
    }

    if scheme == "moodtone" {
      dispatchEvent(type: "deepLink", value: url.absoluteString)
      return true
    }

    if (scheme == "https" || scheme == "http"),
       let host = url.host?.lowercased(),
       (host == "brusan.ar" || host == "www.brusan.ar"),
       (url.path == "/moodtone" || url.path.hasPrefix("/moodtone/")) {
      dispatchEvent(type: "deepLink", value: url.absoluteString)
      return true
    }

    return false
  }

  private func handleIncomingFileURL(_ url: URL) -> Bool {
    guard url.pathExtension.lowercased() == "json" else {
      return false
    }

    let didAccess = url.startAccessingSecurityScopedResource()
    defer {
      if didAccess {
        url.stopAccessingSecurityScopedResource()
      }
      cleanupInboxCopyIfNeeded(url)
    }

    guard let resourceValues = try? url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
          resourceValues.isRegularFile != false else {
      return false
    }
    if let fileSize = resourceValues.fileSize, fileSize > Self.maxImportBytes {
      return false
    }

    guard let handle = try? FileHandle(forReadingFrom: url) else {
      return false
    }
    defer {
      try? handle.close()
    }

    guard let data = try? handle.read(upToCount: Self.maxImportBytes + 1),
          data.count <= Self.maxImportBytes,
          let text = String(data: data, encoding: .utf8) else {
      return false
    }

    dispatchEvent(type: "sharedText", value: text)
    return true
  }

  private func cleanupInboxCopyIfNeeded(_ url: URL) {
    let standardized = url.standardizedFileURL.path
    if let docsURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
      let inboxPath = docsURL.appendingPathComponent("Inbox", isDirectory: true).standardizedFileURL.path
      if standardized.hasPrefix(inboxPath + "/") {
        try? FileManager.default.removeItem(at: url)
      }
    }
  }

  private func dispatchEvent(type: String, value: String) {
    let payload: [String: String] = ["type": type, "value": value]
    let deliver = { [weak self] in
      guard let self = self else { return }
      if let sink = self.eventSink {
        sink(payload)
      } else {
        self.initialEvent = payload
      }
    }
    if Thread.isMainThread {
      deliver()
    } else {
      DispatchQueue.main.async(execute: deliver)
    }
  }
}
