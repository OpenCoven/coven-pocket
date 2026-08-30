import ActivityKit
import SwiftUI
import WidgetKit

struct GoalLiveActivityWidget: Widget {
    /// Engine-reported elapsed time, formatted compactly ("1h 5m").
    private func elapsedText(_ seconds: UInt64) -> String {
        Duration.seconds(Double(seconds)).formatted(
            .units(allowed: [.hours, .minutes], width: .narrow)
        )
    }

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: GoalActivityAttributes.self) { context in
            HStack {
                Image(systemName: "target")
                VStack(alignment: .leading) {
                    Text("Goal in progress")
                    Text("\(context.state.status.capitalized) · turn \(context.state.turnsUsed)/\(context.state.maxTurns)")
                        .font(.caption)
                    Text("\(context.state.model) · elapsed \(elapsedText(context.state.elapsedSeconds))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .activityBackgroundTint(.indigo)
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Image(systemName: "target") }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(context.state.turnsUsed)/\(context.state.maxTurns)")
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Goal in progress")
                        Text("\(context.state.model) · elapsed \(elapsedText(context.state.elapsedSeconds))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            } compactLeading: {
                Image(systemName: "target")
            } compactTrailing: {
                Text("\(context.state.turnsUsed)")
            } minimal: {
                Image(systemName: "target")
            }
        }
    }
}

@main
struct CovenPocketGoalWidgets: WidgetBundle {
    var body: some Widget {
        GoalLiveActivityWidget()
        SessionLiveActivityWidget()
    }
}
