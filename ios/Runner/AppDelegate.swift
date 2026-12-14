import UIKit
import Flutter
import CoreLocation

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate, CLLocationManagerDelegate {
  private static let monitoringKey = "significantLocationMonitoring"
  private let locationManager = CLLocationManager()
  private var channel: FlutterMethodChannel?
  private var pending: CLLocation?
  private var dartReady = false

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let registrar = registrar(forPlugin: "SignificantLocation") {
      let channel = FlutterMethodChannel(
        name: "boing/significant_location",
        binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler { [weak self] call, result in
        self?.handle(call, result: result)
      }
      self.channel = channel
    }
    locationManager.delegate = self
    if UserDefaults.standard.bool(forKey: AppDelegate.monitoringKey) {
      startMonitoring()
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "ready":
      dartReady = true
      deliverPending()
      result(nil)
    case "start":
      UserDefaults.standard.set(true, forKey: AppDelegate.monitoringKey)
      startMonitoring()
      result(nil)
    case "stop":
      UserDefaults.standard.set(false, forKey: AppDelegate.monitoringKey)
      locationManager.stopMonitoringSignificantLocationChanges()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func startMonitoring() {
    guard CLLocationManager.significantLocationChangeMonitoringAvailable() else {
      return
    }
    locationManager.startMonitoringSignificantLocationChanges()
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    pending = locations.last
    deliverPending()
  }

  private func deliverPending() {
    guard dartReady, let location = pending, let channel = channel else {
      return
    }
    pending = nil
    var task = UIBackgroundTaskIdentifier.invalid
    let finish = {
      guard task != .invalid else {
        return
      }
      UIApplication.shared.endBackgroundTask(task)
      task = .invalid
    }
    task = UIApplication.shared.beginBackgroundTask(expirationHandler: finish)
    channel.invokeMethod(
      "location",
      arguments: ["lat": location.coordinate.latitude, "lng": location.coordinate.longitude]
    ) { _ in
      finish()
    }
  }
}
