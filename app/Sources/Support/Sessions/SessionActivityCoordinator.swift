import ActivityKit
import Foundation

/// Mirrors the live agent turn onto a session Live Activity. The activity
/// starts when a turn is claimed and ends when the operation finishes;
/// phase transitions update it in place. Live Activities are optional
/// presentation — failures never interrupt the turn itself.
@MainActor
final class SessionActivityCoordinator {
    private var activity: Activity<SessionActivityAttributes>?
    private var startedAt = Date.now
    private var model = ""

    /// Start (or restart) the activity for a new turn.
    func begin(phase: SessionPhase, model: String) async {
        startedAt = Date.now
        self.model = model
        await update(phase: phase)
    }

    func update(phase: SessionPhase) async {
        let content = ActivityContent(
            state: SessionActivityAttributes.ContentState(
                phase: phase,
                startedAt: startedAt,
                model: model
            ),
            staleDate: nil
        )
        do {
            if let activity {
                await activity.update(content)
            } else {
                activity = try Activity.request(attributes: SessionActivityAttributes(), content: content)
            }
        } catch {
            // Live Activities are optional presentation; the session runs
            // without one.
        }
    }

    func end() async {
        guard let activity else { return }
        await activity.end(nil, dismissalPolicy: .immediate)
        self.activity = nil
    }
}
