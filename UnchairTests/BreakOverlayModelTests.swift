import XCTest
@testable import Unchair

final class BreakOverlayModelTests: XCTestCase {
    func testOverlayIsVisibleOnlyWhileBreakIsDueOrActive() {
        XCTAssertFalse(BreakOverlayModel.shouldPresent(phase: .idle))
        XCTAssertFalse(BreakOverlayModel.shouldPresent(phase: .working(until: Date())))
        XCTAssertFalse(BreakOverlayModel.shouldPresent(phase: .postponed(until: Date())))
        XCTAssertFalse(BreakOverlayModel.shouldPresent(phase: .paused))
        XCTAssertFalse(
            BreakOverlayModel.shouldPresent(phase: .deferredForPresentation(pendingSince: Date()))
        )

        XCTAssertTrue(BreakOverlayModel.shouldPresent(phase: .breakDue))
        XCTAssertTrue(BreakOverlayModel.shouldPresent(phase: .onBreak(endsAt: Date(), verification: .awaitingStand)))
    }

    func testCopyIsMildlyAnnoyingNotAbusive() {
        let model = BreakOverlayModel.due(
            sittingSeconds: 52 * 60,
            breakDuration: .seconds(90),
            verificationStatus: .waitingToStart
        )

        XCTAssertEqual(model.headline, "You've been sitting for 52 minutes.")
        XCTAssertEqual(model.subheadline, "Stand up. Keep moving.")
        XCTAssertFalse(model.subheadline.lowercased().contains("idiot"))
        XCTAssertFalse(model.subheadline.lowercased().contains("stupid"))
        XCTAssertEqual(model.primaryActionTitle, "Start 90s break")
        XCTAssertEqual(model.secondaryActionTitle, "Skip for now")
        XCTAssertEqual(model.escapeHint, "Esc postpones 15 minutes · ⌘Q quits Unchair")
        XCTAssertTrue(model.isPrimaryEnabled)
    }

    func testActiveBreakShowsCameraPreviewSlot() {
        let due = BreakOverlayModel.due(
            sittingSeconds: 50 * 60,
            breakDuration: .seconds(90),
            verificationStatus: .waitingToStart
        )
        XCTAssertFalse(due.showsCameraPreview)

        let active = BreakOverlayModel.active(
            remaining: .seconds(74),
            verificationStatus: .capturing,
            canComplete: false
        )
        XCTAssertTrue(active.showsCameraPreview)
    }

    func testActiveBreakBlocksCompleteUntilVerified() {
        let pending = BreakOverlayModel.active(
            remaining: .seconds(74),
            verificationStatus: .pendingMovement,
            canComplete: false
        )

        XCTAssertEqual(pending.headline, "Break in progress")
        XCTAssertEqual(pending.subheadline, "74s left. Stand up. Move.")
        XCTAssertEqual(pending.verificationText, "Stand up to start verification")
        XCTAssertEqual(pending.primaryActionTitle, "Keep moving…")
        XCTAssertFalse(pending.isPrimaryEnabled)
        XCTAssertTrue(pending.showsVerificationSlot)
        XCTAssertTrue(pending.showsCameraPreview)

        let verified = BreakOverlayModel.active(
            remaining: .seconds(20),
            verificationStatus: .verified,
            canComplete: true,
            proofProgressText: MovementProofStatus.verified(stoodFor: 6, motionScore: 0.4).progressText()
        )
        XCTAssertEqual(verified.primaryActionTitle, "Mark complete")
        XCTAssertTrue(verified.isPrimaryEnabled)
        XCTAssertEqual(verified.verificationText, "Movement verified · you can complete")
    }

    func testAccessibilityActionsAlwaysIncludeQuitPath() {
        let actions = BreakOverlayModel.accessibilityActions
        XCTAssertTrue(actions.contains(.startOrComplete))
        XCTAssertTrue(actions.contains(.skip))
        XCTAssertTrue(actions.contains(.postpone15))
        XCTAssertTrue(actions.contains(.openCameraSettings))
        XCTAssertTrue(actions.contains(.quit))
    }

    func testFailOpenStatesExposeRecoveryCTA() {
        let denied = BreakOverlayModel.active(
            remaining: .seconds(40),
            verificationStatus: .permissionDenied,
            canComplete: true
        )
        XCTAssertEqual(denied.recoveryActionTitle, "Open Camera Privacy Settings")
        XCTAssertTrue(denied.verificationText.contains("still mark complete"))

        let busy = BreakOverlayModel.active(
            remaining: .seconds(40),
            verificationStatus: .cameraBusy,
            canComplete: true
        )
        XCTAssertEqual(busy.recoveryActionTitle, "Open Camera Settings")
        XCTAssertTrue(busy.verificationText.contains("busy"))

        let unavailable = BreakOverlayModel.active(
            remaining: .seconds(40),
            verificationStatus: .cameraUnavailable,
            canComplete: true
        )
        XCTAssertEqual(unavailable.recoveryActionTitle, "Open Camera Settings")
        XCTAssertNil(
            BreakOverlayModel.active(
                remaining: .seconds(40),
                verificationStatus: .verified,
                canComplete: true
            ).recoveryActionTitle
        )
    }
}
