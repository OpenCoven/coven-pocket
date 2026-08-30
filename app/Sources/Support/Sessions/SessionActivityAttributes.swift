import ActivityKit
import Foundation

/// Phase of an on-device agent turn, surfaced by the session Live Activity
/// and its Dynamic Island presentation. Raw values are the Codable payload
/// for the Live Activity state, so they must stay stable.
enum SessionPhase: String, Codable, Hashable {
    case thinking
    case runningTool
    case awaitingApproval

    var label: String {
        switch self {
        case .thinking: return "Thinking"
        case .runningTool: return "Running tools"
        case .awaitingApproval: return "Awaiting approval"
        }
    }

    var symbolName: String {
        switch self {
        case .thinking: return "brain"
        case .runningTool: return "wrench.and.screwdriver"
        case .awaitingApproval: return "hand.raised"
        }
    }
}

struct SessionActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        let phase: SessionPhase
        /// Turn start; the widgets render a live elapsed timer from it.
        let startedAt: Date
        let model: String
    }

}
