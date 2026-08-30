import ActivityKit
import SwiftUI
import WidgetKit

/// Lock Screen banner + Dynamic Island for an active agent turn: phase,
/// elapsed timer, and model. No conversation content is shown.
struct SessionLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SessionActivityAttributes.self) { context in
            HStack(spacing: 12) {
                Image(systemName: context.state.phase.symbolName)
                    .font(.title3)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Agent active")
                        .font(.subheadline.weight(.semibold))
                    Text("\(context.state.phase.label) · \(context.state.model)")
                        .font(.caption)
                        .lineLimit(1)
                }
                Spacer()
                Text(context.state.startedAt, style: .timer)
                    .font(.caption.monospacedDigit())
            }
            .activityBackgroundTint(.indigo)
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: context.state.phase.symbolName)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.phase.label)
                        .font(.headline)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.startedAt, style: .timer)
                        .font(.caption.monospacedDigit())
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.state.model)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            } compactLeading: {
                Image(systemName: context.state.phase.symbolName)
            } compactTrailing: {
                Text(context.state.startedAt, style: .timer)
                    .font(.caption2.monospacedDigit())
            } minimal: {
                Image(systemName: context.state.phase.symbolName)
            }
        }
    }
}
