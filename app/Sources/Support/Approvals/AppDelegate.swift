import UIKit
import UserNotifications

/// Owns the notification center delegate. Approval actions resolve through
/// `ApprovalResponseCenter`; taps open the chat tab where the approval
/// sheet is presented. Foreground banners stay suppressed because the
/// sheet is already showing.
@MainActor
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        ApprovalNotifier().registerCategories()
        return true
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        guard isApproval(notification.request.content) else { return [.banner] }
        return []
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        guard isApproval(response.notification.request.content),
              let requestID = ApprovalAlertComposer.requestID(from: response.notification.request.content.userInfo)
        else { return }
        switch response.actionIdentifier {
        case ApprovalAlertComposer.approveActionID:
            await ApprovalResponseCenter.shared.resolve(requestID: requestID, decision: .allow)
        case ApprovalAlertComposer.denyActionID:
            await ApprovalResponseCenter.shared.resolve(requestID: requestID, decision: .deny)
        default:
            await MainActor.run { AppRouter.shared.openChat(prompt: nil) }
        }
    }

    private nonisolated func isApproval(_ content: UNNotificationContent) -> Bool {
        content.categoryIdentifier.hasPrefix(ApprovalAlertComposer.categoryPrefix)
    }
}
