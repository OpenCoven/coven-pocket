import ActivityKit
import Foundation

@MainActor
final class GoalActivityCoordinator {
    private var activity: Activity<GoalActivityAttributes>?

    func update(_ snapshot: GoalSnapshot, model: String) async {
        let attributes = GoalActivityAttributes()
        let content = ActivityContent(state: state(for: snapshot, model: model), staleDate: nil)
        do {
            if let activity {
                await activity.update(content)
            } else {
                activity = try Activity.request(attributes: attributes, content: content)
            }
        } catch {
            // Live Activities are optional presentation; durable goal state is
            // always owned by the Rust store and must continue without one.
        }
    }

    func apply(_ result: GoalRunResult, model: String) async {
        if let snapshot = result.snapshot,
           snapshot.status == .active || snapshot.status == .paused {
            await update(snapshot, model: model)
        } else {
            await end()
        }
    }

    func end() async {
        guard let activity else { return }
        await activity.end(nil, dismissalPolicy: .immediate)
        self.activity = nil
    }

    private func state(for snapshot: GoalSnapshot, model: String) -> GoalActivityAttributes.ContentState {
        GoalActivityAttributes.ContentState(
            status: String(describing: snapshot.status).lowercased(),
            turnsUsed: snapshot.turnsUsed,
            maxTurns: snapshot.maxTurns,
            tokensUsed: snapshot.tokensUsed,
            tokenBudget: snapshot.tokenBudget,
            elapsedSeconds: snapshot.elapsedSeconds,
            model: model
        )
    }
}
