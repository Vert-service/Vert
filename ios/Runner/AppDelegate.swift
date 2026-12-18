import Flutter
import Photos
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: "vert/instagram",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel.setMethodCallHandler { call, result in
      guard let args = call.arguments as? [String: Any],
        let image = (args["image"] as? FlutterStandardTypedData)?.data
      else {
        result(FlutterError(code: "args", message: "image is required", details: nil))
        return
      }
      switch call.method {
      case "story":
        InstagramShare.story(image, appId: args["appId"] as? String ?? "", result: result)
      case "post":
        InstagramShare.post(image, result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

private enum InstagramShare {
  static func story(_ image: Data, appId: String, result: @escaping FlutterResult) {
    guard !appId.isEmpty,
      let url = URL(string: "instagram-stories://share?source_application=\(appId)"),
      UIApplication.shared.canOpenURL(url)
    else {
      result(false)
      return
    }
    UIPasteboard.general.setItems(
      [["com.instagram.sharedSticker.backgroundImage": image]],
      options: [.expirationDate: Date().addingTimeInterval(300)])
    UIApplication.shared.open(url, options: [:]) { result($0) }
  }

  // 게시글: 사진 보관함에 저장한 뒤 인스타그램에서 그 사진을 연다
  static func post(_ image: Data, result: @escaping FlutterResult) {
    guard #available(iOS 14, *),
      let scheme = URL(string: "instagram://app"), UIApplication.shared.canOpenURL(scheme)
    else {
      result(false)
      return
    }
    PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
      guard status == .authorized || status == .limited else {
        DispatchQueue.main.async { result(false) }
        return
      }
      var identifier: String?
      PHPhotoLibrary.shared().performChanges({
        let request = PHAssetCreationRequest.forAsset()
        request.addResource(with: .photo, data: image, options: nil)
        identifier = request.placeholderForCreatedAsset?.localIdentifier
      }) { saved, _ in
        DispatchQueue.main.async {
          guard saved,
            let id = identifier?.addingPercentEncoding(withAllowedCharacters: .alphanumerics),
            let url = URL(string: "instagram://library?LocalIdentifier=\(id)")
          else {
            result(false)
            return
          }
          UIApplication.shared.open(url, options: [:]) { result($0) }
        }
      }
    }
  }
}
