import UIKit
import Flutter
import CoreLocation

@main
@objc class AppDelegate: FlutterAppDelegate, CLLocationManagerDelegate {
  private static let monitoringKey = "significantLocationMonitoring"
  private static let alwaysRequestedKey = "locationAlwaysRequested"
  private let locationManager = CLLocationManager()
  private var channel: FlutterMethodChannel?
  private var pending: CLLocation?
  private var dartReady = false
  private var permissionResult: FlutterResult?
  private var prompted = false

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
    if let registrar = registrar(forPlugin: "BackgroundLocation") {
      FlutterMethodChannel(
        name: "boing/background_location",
        binaryMessenger: registrar.messenger()
      ).setMethodCallHandler { [weak self] call, result in
        if call.method == "request" {
          self?.requestAlways(result)
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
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

  private func requestAlways(_ result: @escaping FlutterResult) {
    let status = locationManager.authorizationStatus
    if status == .authorizedAlways {
      result(true)
      return
    }
    let defaults = UserDefaults.standard
    if status != .authorizedWhenInUse || defaults.bool(forKey: AppDelegate.alwaysRequestedKey) {
      if let settings = URL(string: UIApplication.openSettingsURLString) {
        UIApplication.shared.open(settings)
      }
      result(false)
      return
    }
    defaults.set(true, forKey: AppDelegate.alwaysRequestedKey)
    permissionResult?(false)
    permissionResult = result
    prompted = false
    locationManager.requestAlwaysAuthorization()
    DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
      if self?.prompted == false {
        self?.finishPermissionRequest()
      }
    }
  }

  private func finishPermissionRequest() {
    guard let result = permissionResult else {
      return
    }
    permissionResult = nil
    result(locationManager.authorizationStatus == .authorizedAlways)
  }

  override func applicationWillResignActive(_ application: UIApplication) {
    prompted = true
    super.applicationWillResignActive(application)
  }

  override func applicationDidBecomeActive(_ application: UIApplication) {
    super.applicationDidBecomeActive(application)
    finishPermissionRequest()
  }

  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    finishPermissionRequest()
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
