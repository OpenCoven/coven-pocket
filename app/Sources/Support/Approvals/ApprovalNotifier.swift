import Foundation
import UserNotifications

/// Posts and cancels the time-sensitive alerts for pending approvals.
/// Authorization is requested on first use, not at launch, so the system
/// prompt lands next to the first approval it serves. Foreground banners
/// are suppressed by the notification delegate — the approval sheet is
/// already on screen.
@MainActor
final class ApprovalNotifier {
    private let center: UNUserNotificationCenter
    private var authorizationGranted: Bool?

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    /// Registers the alert categories (once per launch, from the app
    /// delegate): actionable approve/deny under the policy that allows
    /// remote resolution, review-only otherwise.
    func registerCategories() {
        let approve = UNNotificationAction(
            identifier: ApprovalAlertComposer.approveActionID,
            title: "Approve",
            options: [.authenticationRequired]
        )
        let deny = UNNotificationAction(
            identifier: ApprovalAlertComposer.denyActionID,
            title: "Deny",
            options: [.destructive]
        )
        let actionable = UNNotificationCategory(
            identifier: ApprovalAlertComposer.actionableCategoryID,
            actions: [approve, deny],
            intentIdentifiers: []
        )
        let review = UNNotificationCategory(
            identifier: ApprovalAlertComposer.reviewCategoryID,
            actions: [],
            intentIdentifiers: []
        )
        center.setNotificationCategories([actionable, review])
    }

    func post(_ alert: ApprovalAlertContent) async {
        guard await ensureAuthorization() else { return }
        let content = UNMutableNotificationContent()
        content.title = alert.title
        content.body = alert.body
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        content.categoryIdentifier = alert.actionable
            ? ApprovalAlertComposer.actionableCategoryID
            : ApprovalAlertComposer.reviewCategoryID
        content.userInfo = [ApprovalAlertComposer.requestIDKey: NSNumber(value: alert.requestID)]

        let request = UNNotificationRequest(
            identifier: ApprovalAlertComposer.requestIdentifier(for: alert.requestID),
            content: content,
            trigger: nil
        )
        try? await center.add(request)
    }

    func cancel(requestID: UInt64) async {
        let identifier = ApprovalAlertComposer.requestIdentifier(for: requestID)
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
    }

    /// Approval alerts are the only notifications Coven Pocket schedules,
    /// so clearing everything on session reset is safe.
    func cancelAll() async {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }

    private func ensureAuthorization() async -> Bool {
        if let authorizationGranted { return authorizationGranted }
        let granted = (try? await center.requestAuthorization(
            options: [.alert, .sound, .timeSensitive]
        )) ?? false
        authorizationGranted = granted
        return granted
    }
}
