import Foundation

/// Pure description of one time-sensitive approval alert. Building the
/// UserNotifications request stays in `ApprovalNotifier`; tests exercise
/// this value type without a notification center.
struct ApprovalAlertContent: Equatable {
    let requestID: UInt64
    let title: String
    let body: String
    let actionable: Bool
}

enum ApprovalAlertComposer {
    static let categoryPrefix = "coven.approval"
    static let actionableCategoryID = "\(categoryPrefix).action"
    static let reviewCategoryID = "\(categoryPrefix).review"
    static let approveActionID = "\(categoryPrefix).approve"
    static let denyActionID = "\(categoryPrefix).deny"
    static let requestIDKey = "requestID"

    /// Resolving a gated write from the notification means approving a
    /// change without opening it. That is allowed only under the permission
    /// mode that already permits unattended edits; otherwise the alert only
    /// routes to the approval sheet.
    static func allowsRemoteResolution(permissionMode: ChatPermissionMode) -> Bool {
        permissionMode == .acceptEdits
    }

    static func content(
        for request: ChatPermissionRequest,
        permissionMode: ChatPermissionMode
    ) -> ApprovalAlertContent {
        ApprovalAlertContent(
            requestID: request.requestId,
            title: "Approve \(request.toolName)?",
            body: body(for: request.paths),
            actionable: allowsRemoteResolution(permissionMode: permissionMode)
        )
    }

    /// Stable notification identifier so pending alerts can be cancelled
    /// when the approval is answered in the app.
    static func requestIdentifier(for requestID: UInt64) -> String {
        "\(categoryPrefix).\(requestID)"
    }

    /// Reads the request id back from delivered-notification user info.
    static func requestID(from userInfo: [AnyHashable: Any]) -> UInt64? {
        guard let value = userInfo[requestIDKey] as? Int, value >= 0 else { return nil }
        return UInt64(value)
    }

    private static func body(for paths: String) -> String {
        paths.isEmpty ? "Open Coven Pocket to review the request." : "Files: \(paths)"
    }
}
