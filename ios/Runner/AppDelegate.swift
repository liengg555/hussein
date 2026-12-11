import ContactsUI
import Flutter
import StoreKit
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, CNContactPickerDelegate {
  private var pendingContactResult: FlutterResult?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let messenger = engineBridge.applicationRegistrar.messenger()

    let contactsChannel = FlutterMethodChannel(
      name: "diesel_generator_app/contacts",
      binaryMessenger: messenger
    )
    contactsChannel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return }
      if call.method == "pickContact" {
        self.presentContactPicker(result: result)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }

    let systemChannel = FlutterMethodChannel(
      name: "diesel_generator_app/system",
      binaryMessenger: messenger
    )
    systemChannel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return }
      switch call.method {
      case "checkNotificationPermission":
        UNUserNotificationCenter.current().getNotificationSettings { settings in
          let granted = settings.authorizationStatus == .authorized ||
            settings.authorizationStatus == .provisional
          DispatchQueue.main.async { result(granted) }
        }
      case "requestNotificationPermission":
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
          DispatchQueue.main.async { result(granted) }
        }
      case "sendNotification":
        let args = call.arguments as? [String: Any]
        let notifId = "\(args?["id"] as? Int ?? Int(Date().timeIntervalSince1970))"
        let title = args?["title"] as? String ?? "ديزل مولدة"
        let body = args?["body"] as? String ?? ""

        UNUserNotificationCenter.current().getNotificationSettings { settings in
          let alreadyGranted = settings.authorizationStatus == .authorized ||
            settings.authorizationStatus == .provisional
          if alreadyGranted {
            self.deliverNotification(id: notifId, title: title, body: body)
            DispatchQueue.main.async {
              result(["sent": true, "permissionGranted": true])
            }
          } else {
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
              if granted {
                self.deliverNotification(id: notifId, title: title, body: body)
              }
              DispatchQueue.main.async {
                result(["sent": granted, "permissionGranted": granted])
              }
            }
          }
        }
      case "openNotificationSettings":
        DispatchQueue.main.async {
          let urlStr: String
          if #available(iOS 16.0, *) {
            urlStr = UIApplication.openNotificationSettingsURLString
          } else {
            urlStr = UIApplication.openSettingsURLString
          }
          if let url = URL(string: urlStr) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
          }
          result(true)
        }
      case "openStoreListing":
        DispatchQueue.main.async {
          if let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first {
            SKStoreReviewController.requestReview(in: scene)
          }
          result(true)
        }
      case "loadOwnerAccount":
        let defaults = UserDefaults.standard
        let isRegistered = defaults.bool(forKey: "owner_is_registered")
        let stationName = defaults.string(forKey: "owner_station_name") ?? ""
        let managerName = defaults.string(forKey: "owner_manager_name") ?? ""
        let ownerPhone = defaults.string(forKey: "owner_phone") ?? ""
        let email = defaults.string(forKey: "owner_email") ?? ""
        let uid = defaults.string(forKey: "owner_uid") ?? ""
        let idToken = defaults.string(forKey: "owner_id_token") ?? ""
        let refreshToken = defaults.string(forKey: "owner_refresh_token") ?? ""
        result([
          "isRegistered": isRegistered,
          "stationName": stationName,
          "managerName": managerName,
          "ownerPhone": ownerPhone,
          "email": email,
          "uid": uid,
          "idToken": idToken,
          "refreshToken": refreshToken,
        ])
      case "saveOwnerAccount":
        let args = call.arguments as? [String: Any]
        let stationName = args?["stationName"] as? String ?? ""
        let managerName = args?["managerName"] as? String ?? ""
        let ownerPhone = args?["ownerPhone"] as? String ?? ""
        let email = args?["email"] as? String ?? ""
        let uid = args?["uid"] as? String ?? ""
        let idToken = args?["idToken"] as? String ?? ""
        let refreshToken = args?["refreshToken"] as? String ?? ""
        let isRegistered = args?["isRegistered"] as? Bool ?? true
        let defaults = UserDefaults.standard
        defaults.set(isRegistered, forKey: "owner_is_registered")
        defaults.set(stationName, forKey: "owner_station_name")
        defaults.set(managerName, forKey: "owner_manager_name")
        defaults.set(ownerPhone, forKey: "owner_phone")
        defaults.set(email, forKey: "owner_email")
        defaults.set(uid, forKey: "owner_uid")
        defaults.set(idToken, forKey: "owner_id_token")
        defaults.set(refreshToken, forKey: "owner_refresh_token")
        result(true)
      case "pickGoogleAccount":
        result(nil)
      case "saveLocalBackup":
        let args = call.arguments as? [String: Any]
        let rawName = args?["fileName"] as? String ?? "diesel_station_backup.json"
        let content = args?["content"] as? String ?? ""
        let path = self.writeLocalBackupFile(fileName: rawName, content: content)
        result([
          "saved": path != nil,
          "path": path ?? "",
        ])
      case "loadLocalBackup":
        let args = call.arguments as? [String: Any]
        let rawName = args?["fileName"] as? String ?? "diesel_station_backup.json"
        result(self.readLocalBackupFile(fileName: rawName))
      case "exportBackupToPhoneFile":
        let args = call.arguments as? [String: Any]
        let rawName = args?["fileName"] as? String ?? "diesel_station_backup.json"
        let content = args?["content"] as? String ?? ""
        let path = self.writeLocalBackupFile(fileName: rawName, content: content)
        result(path != nil)
      case "importBackupFromPhoneFile":
        let args = call.arguments as? [String: Any]
        let rawName = args?["fileName"] as? String ?? "diesel_station_backup.json"
        result(self.readLocalBackupFile(fileName: rawName))
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func sanitizeBackupFileName(_ raw: String) -> String {
    let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
      .replacingOccurrences(of: "[^a-zA-Z0-9._-]", with: "_", options: .regularExpression)
    return cleaned.hasSuffix(".json") ? cleaned : "\(cleaned).json"
  }

  private func writeLocalBackupFile(fileName: String, content: String) -> String? {
    guard !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
    let safeName = sanitizeBackupFileName(fileName)
    guard let docsUrl = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
      return nil
    }
    let folderUrl = docsUrl.appendingPathComponent("DieselGenerator", isDirectory: true)
    do {
      try FileManager.default.createDirectory(at: folderUrl, withIntermediateDirectories: true)
      let fileUrl = folderUrl.appendingPathComponent(safeName)
      try content.write(to: fileUrl, atomically: true, encoding: .utf8)
      return "Documents/DieselGenerator/\(safeName)"
    } catch {
      return nil
    }
  }

  private func readLocalBackupFile(fileName: String) -> String? {
    let safeName = sanitizeBackupFileName(fileName)
    guard let docsUrl = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
      return nil
    }
    let fileUrl = docsUrl
      .appendingPathComponent("DieselGenerator", isDirectory: true)
      .appendingPathComponent(safeName)
    guard FileManager.default.fileExists(atPath: fileUrl.path) else { return nil }
    return try? String(contentsOf: fileUrl, encoding: .utf8)
  }

  private func deliverNotification(id: String, title: String, body: String) {
    let content = UNMutableNotificationContent()
    content.title = title
    content.body = body
    content.sound = .default
    let request = UNNotificationRequest(identifier: id, content: content, trigger: nil)
    UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    if #available(iOS 14.0, *) {
      completionHandler([.banner, .sound, .badge])
    } else {
      completionHandler([.alert, .sound, .badge])
    }
  }

  private func presentContactPicker(result: @escaping FlutterResult) {
    if pendingContactResult != nil {
      result(FlutterError(code: "BUSY", message: "Contact picker is already active", details: nil))
      return
    }
    guard let presenter = topViewController() else {
      result(FlutterError(code: "NO_VIEW", message: "Unable to find active view controller", details: nil))
      return
    }
    pendingContactResult = result
    let picker = CNContactPickerViewController()
    picker.delegate = self
    picker.displayedPropertyKeys = [CNContactPhoneNumbersKey]
    presenter.present(picker, animated: true)
  }

  private func topViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
    let keyWindow = scenes
      .flatMap { $0.windows }
      .first { $0.isKeyWindow } ?? scenes.first?.windows.first
    var top = keyWindow?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }

  func contactPicker(_ picker: CNContactPickerViewController, didSelect contactProperty: CNContactProperty) {
    let contact = contactProperty.contact
    let fullName = CNContactFormatter.string(from: contact, style: .fullName)
      ?? "\(contact.givenName) \(contact.familyName)".trimmingCharacters(in: .whitespaces)
    let phone = (contactProperty.value as? CNPhoneNumber)?.stringValue
      ?? contact.phoneNumbers.first?.value.stringValue
      ?? ""
    let callback = pendingContactResult
    pendingContactResult = nil
    callback?(["name": fullName, "phone": phone])
  }

  func contactPickerDidCancel(_ picker: CNContactPickerViewController) {
    let callback = pendingContactResult
    pendingContactResult = nil
    callback?(nil)
  }
}
