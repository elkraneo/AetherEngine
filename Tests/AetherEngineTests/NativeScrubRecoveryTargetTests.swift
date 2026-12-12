import Testing
@testable import AetherEngine

@Suite("Native AVKit scrub recovery target", .serialized)
struct NativeScrubRecoveryTargetTests {

    @MainActor
    @Test("noteNativeScrubTarget aims recovery at the backward rewind target until rendered lands")
    func hostNotedBackwardScrubOwnsRecoveryUntilLanded() throws {
        let engine = try AetherEngine()
        engine.renderedPositionMirror.set(5400)

        engine.noteNativeScrubTarget(itemSeconds: 0)
        #expect(engine.effectiveRecoverySeekClockTarget == 0)
        #expect(AetherEngine.recoveryAnchorPosition(
            frozenPosition: 5400,
            pendingSeekTarget: engine.effectiveRecoverySeekClockTarget,
            currentRendered: 5400
        ) == 0)

        // Frozen pre-scrub frames must not retire the recovery target.
        engine.reconcileNativeScrubRecoveryTarget(rendered: 5400)
        #expect(engine.effectiveRecoverySeekClockTarget == 0)

        // Landing near 0 retires the recovery target.
        engine.reconcileNativeScrubRecoveryTarget(rendered: 0.25)
        #expect(engine.effectiveRecoverySeekClockTarget == nil)
    }

    @MainActor
    @Test("organic forward playback far from the scrub target retires it as stale")
    func organicProgressRetiresStaleNativeScrub() throws {
        let engine = try AetherEngine()
        engine.renderedPositionMirror.set(5400)
        engine.noteNativeScrubTarget(itemSeconds: 0)

        for step in stride(from: 5400.5, through: 5403.5, by: 0.5) {
            engine.reconcileNativeScrubRecoveryTarget(rendered: step)
        }
        #expect(engine.effectiveRecoverySeekClockTarget == nil)
    }

    @MainActor
    @Test("in-flight native scrub restart records recovery target and programmatic seek takes precedence")
    func restartFallbackAndProgrammaticPrecedence() throws {
        let engine = try AetherEngine()
        engine.renderedPositionMirror.set(5400)

        engine.setNativeScrubSeek(inFlight: true, target: 12, playlistTarget: 12)
        #expect(engine.effectiveRecoverySeekClockTarget == 12)

        // Programmatic seek overrides native scrub target.
        engine.setPendingRecoverySeekTarget(300)
        #expect(engine.effectiveRecoverySeekClockTarget == 300)
        engine.setPendingRecoverySeekTarget(nil)
        #expect(engine.effectiveRecoverySeekClockTarget == 12)

        engine.clearNativeScrubRecoveryTarget()
        #expect(engine.effectiveRecoverySeekClockTarget == nil)
    }

    @MainActor
    @Test("renderedDisplayTime strips container sourcePresentationOrigin from sourceTime")
    func renderedDisplayTimeStripsContainerOrigin() throws {
        let engine = try AetherEngine()
        engine.sourcePresentationOrigin = 5400
        engine.clock.sourceTime = 5490
        #expect(engine.renderedDisplayTime == 90)

        engine.sourcePresentationOrigin = 0
        engine.clock.sourceTime = 42.5
        #expect(engine.renderedDisplayTime == 42.5)
    }
}
