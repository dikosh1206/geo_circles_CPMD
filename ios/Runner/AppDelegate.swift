import Flutter
import UIKit
import GoogleMaps // ИСПРАВЛЕНО: Добавили импорт Google Maps

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // ИСПРАВЛЕНО: Инициализируем карты твоим API-ключом (вставь сюда свой ключ от Google Maps)
    GMSServices.provideAPIKey("AIzaSyADDiYYQzTRH5XcJZGq_6oY1gSqk5Kmni4")

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}