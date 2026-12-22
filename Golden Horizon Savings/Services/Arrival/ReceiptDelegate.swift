import AdjustSdk
import AppTrackingTransparency
import FirebaseCore
import FirebaseMessaging
import UIKit
import UserNotifications

final class ReceiptDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate, MessagingDelegate, AdjustDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        if FirebaseApp.app() == nil { FirebaseApp.configure() }
        Messaging.messaging().delegate = self
        UNUserNotificationCenter.current().delegate = self
        if let configuration = ADJConfig(appToken: "l6dvxbdgstfk", environment: ADJEnvironmentProduction) {
            configuration.delegate = self
            configuration.attConsentWaitingInterval = 30
            configuration.logLevel = .warn
            Adjust.initSdk(configuration)
        }
        if let push = options?[.remoteNotification] as? [AnyHashable: Any] {
            LaunchReceipt.notice = LaunchReceipt.pushIdentifier(push)
        }
        Messaging.messaging().token { token, _ in
            if let token, !token.isEmpty {
                DispatchQueue.main.async { LaunchReceipt.token = token }
            }
        }
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken token: Data) {
        Messaging.messaging().apnsToken = token
        Adjust.setPushToken(token)
    }

    func messaging(_ messaging: Messaging, didReceiveRegistrationToken token: String?) {
        guard let token, !token.isEmpty else { return }
        DispatchQueue.main.async { LaunchReceipt.token = token }
    }

    func adjustAttributionChanged(_ attribution: ADJAttribution?) {
        DispatchQueue.main.async { Self.store(attribution) }
    }

    static func store(_ attribution: ADJAttribution?) {
        guard ATTrackingManager.trackingAuthorizationStatus == .authorized,
              let values = attribution?.jsonResponse,
              let bytes = try? JSONSerialization.data(withJSONObject: values) else { return }
        LaunchReceipt.attribution = String(data: bytes, encoding: .utf8)
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completion: @escaping (UNNotificationPresentationOptions) -> Void) {
        completion([.banner, .sound, .badge])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completion: @escaping () -> Void) {
        if response.notification.request.trigger is UNPushNotificationTrigger {
            LaunchReceipt.notice = LaunchReceipt.pushIdentifier(response.notification.request.content.userInfo)
            NotificationCenter.default.post(name: LaunchReceipt.selected, object: nil)
        }
        completion()
    }
}
