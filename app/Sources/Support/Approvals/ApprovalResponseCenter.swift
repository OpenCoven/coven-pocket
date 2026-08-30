import Foundation

/// Bridges notification actions to live approvals. `ChatModel` registers a
/// responder when an approval arrives; the notification delegate resolves
/// through here. Registrations live only for the current process — after a
/// relaunch the actions degrade to opening the app, which matches the
/// engine dropping unanswered responders as denials.
@MainActor
final class ApprovalResponseCenter {
    static let shared = ApprovalResponseCenter()

    private var responders: [UInt64: @MainActor (ChatPermissionDecision) -> Void] = [:]

    func register(
        requestID: UInt64,
        respond: @escaping @MainActor (ChatPermissionDecision) -> Void
    ) {
        responders[requestID] = respond
    }

    func discard(requestID: UInt64) {
        responders[requestID] = nil
    }

    func discardAll() {
        responders.removeAll()
    }

    /// Resolve one registration exactly once; unknown ids are ignored.
    func resolve(requestID: UInt64, decision: ChatPermissionDecision) async {
        guard let respond = responders.removeValue(forKey: requestID) else { return }
        respond(decision)
    }
}
