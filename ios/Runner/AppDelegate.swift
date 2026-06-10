import Flutter
import UIKit
import AVFoundation

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  var methodChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let controller : FlutterViewController = window?.rootViewController as! FlutterViewController
    methodChannel = FlutterMethodChannel(name: "com.campulse.emergency/trigger", binaryMessenger: controller.binaryMessenger)

    // Listen to Volume Button Press for Silent SOS Trigger
    do {
      try AVAudioSession.sharedInstance().setActive(true)
      NotificationCenter.default.addObserver(
        self,
        selector: #selector(volumeDidChange),
        name: NSNotification.Name(rawValue: "AVSystemController_SystemVolumeDidChangeNotification"),
        object: nil
      )
    } catch {
      print("Failed to initialize AVAudioSession for Volume SOS Trigger")
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  @objc func volumeDidChange(notification: NSNotification) {
    // Trigger silent tactical SOS to Flutter when volume button is pressed
    methodChannel?.invokeMethod("physicalButtonTrigger", arguments: nil)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}

