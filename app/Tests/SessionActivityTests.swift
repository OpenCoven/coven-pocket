import XCTest
@testable import CovenPocket

final class SessionActivityTests: XCTestCase {
    func testPhaseRawValuesAreStableCodablePayload() {
        XCTAssertEqual(SessionPhase.thinking.rawValue, "thinking")
        XCTAssertEqual(SessionPhase.runningTool.rawValue, "runningTool")
        XCTAssertEqual(SessionPhase.awaitingApproval.rawValue, "awaitingApproval")
    }

    func testPhaseLabelsAndSymbolsArePresent() {
        for phase in [SessionPhase.thinking, .runningTool, .awaitingApproval] {
            XCTAssertFalse(phase.label.isEmpty, "missing label for \(phase.rawValue)")
            XCTAssertFalse(phase.symbolName.isEmpty, "missing symbol for \(phase.rawValue)")
        }
    }

    func testPhaseRoundTripsThroughCodable() throws {
        let state = SessionActivityAttributes.ContentState(
            phase: .runningTool,
            startedAt: Date(timeIntervalSince1970: 1_000),
            model: "claude-sonnet-4"
        )
        let data = try JSONEncoder().encode(state)
        let decoded = try JSONDecoder().decode(
            SessionActivityAttributes.ContentState.self,
            from: data
        )
        XCTAssertEqual(decoded, state)
    }
}
