import XCTest
@testable import CovenPocket

final class ApprovalNotificationsTests: XCTestCase {
    private func request(
        id: UInt64 = 7,
        tool: String = "Edit",
        paths: String = "src/main.swift",
        preview: String = ""
    ) -> ChatPermissionRequest {
        ChatPermissionRequest(requestId: id, toolName: tool, paths: paths, preview: preview)
    }

    func testContentUsesToolNameAndFilePaths() {
        let alert = ApprovalAlertComposer.content(
            for: request(tool: "Write", paths: "a.swift, b.swift"),
            permissionMode: .default
        )
        XCTAssertEqual(alert.requestID, 7)
        XCTAssertEqual(alert.title, "Approve Write?")
        XCTAssertEqual(alert.body, "Files: a.swift, b.swift")
        XCTAssertFalse(alert.actionable)
    }

    func testEmptyPathsFallBackToReviewPrompt() {
        let alert = ApprovalAlertComposer.content(for: request(paths: ""), permissionMode: .default)
        XCTAssertEqual(alert.body, "Open Coven Pocket to review the request.")
    }

    func testRemoteResolutionFollowsPermissionPolicy() {
        XCTAssertFalse(ApprovalAlertComposer.allowsRemoteResolution(permissionMode: .default))
        XCTAssertTrue(ApprovalAlertComposer.allowsRemoteResolution(permissionMode: .acceptEdits))
        XCTAssertFalse(ApprovalAlertComposer.allowsRemoteResolution(permissionMode: .plan))
    }

    func testRequestIdentifierRoundTripsThroughUserInfo() {
        XCTAssertEqual(ApprovalAlertComposer.requestIdentifier(for: 42), "coven.approval.42")
        XCTAssertEqual(
            ApprovalAlertComposer.requestID(
                from: [ApprovalAlertComposer.requestIDKey: NSNumber(value: UInt64(42))]
            ),
            42
        )
        XCTAssertNil(ApprovalAlertComposer.requestID(from: ["other": 1]))
        XCTAssertNil(ApprovalAlertComposer.requestID(from: [ApprovalAlertComposer.requestIDKey: -1]))
    }
}

@MainActor
final class ApprovalResponseCenterTests: XCTestCase {
    func testResolveDeliversDecisionExactlyOnce() async {
        let center = ApprovalResponseCenter()
        var decisions: [ChatPermissionDecision] = []
        center.register(requestID: 1) { decisions.append($0) }
        await center.resolve(requestID: 1, decision: .allow)
        XCTAssertEqual(decisions, [.allow])
        await center.resolve(requestID: 1, decision: .deny)
        XCTAssertEqual(decisions, [.allow])
    }

    func testDiscardDropsRegistrationWithoutResponding() async {
        let center = ApprovalResponseCenter()
        var called = false
        center.register(requestID: 5) { _ in called = true }
        center.discard(requestID: 5)
        await center.resolve(requestID: 5, decision: .deny)
        XCTAssertFalse(called)
    }

    func testDiscardAllClearsEveryRegistration() async {
        let center = ApprovalResponseCenter()
        var calls = 0
        center.register(requestID: 1) { _ in calls += 1 }
        center.register(requestID: 2) { _ in calls += 1 }
        center.discardAll()
        await center.resolve(requestID: 1, decision: .allow)
        await center.resolve(requestID: 2, decision: .allow)
        XCTAssertEqual(calls, 0)
    }

    func testUnknownRequestIDsAreIgnored() async {
        let center = ApprovalResponseCenter()
        await center.resolve(requestID: 99, decision: .allow)
    }
}
