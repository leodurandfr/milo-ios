import Testing
@testable import Milo_iOS

/// Ce que chaque changement du volume de l'iPhone dit d'un appui, app au
/// premier plan (`MiloVolumeButtons`).
struct VolumeButtonTrackerTests {

    @Test("A press is read by its direction from the last level seen")
    func direction() {
        var tracker = VolumeButtonTracker(level: 0.5)
        #expect(tracker.observe(0.55) == .press(1))
        #expect(tracker.observe(0.6) == .press(1))
        #expect(tracker.observe(0.55) == .press(-1))
    }

    @Test("The step size does not matter: 0.05 on this iPhone, 1/16 elsewhere")
    func anyStepSize() {
        var tracker = VolumeButtonTracker(level: 0.5)
        #expect(tracker.observe(0.5 + 1.0 / 16) == .press(1))
        #expect(tracker.observe(0.5 + 1.0 / 16 - 0.05) == .press(-1))
    }

    /// The device trace of 10/11/2026, 01:21: from 0, a "+" landed on 0.05 and,
    /// read against a fixed anchor of 0.125, went to Milō as a "−".
    @Test("A press from the floor reads the right way, whatever was asked")
    func pressFromTheFloor() {
        var tracker = VolumeButtonTracker(level: 0)
        #expect(tracker.observe(0.05) == .press(1))
    }

    @Test("Our recentering, a jump to the middle, is never a press")
    func recenteringIsNotAPress() {
        var tracker = VolumeButtonTracker(level: 0.05)
        #expect(tracker.observe(0.5) == .resynced)
        #expect(tracker.level == 0.5)
        // ... and the next press is read from there.
        #expect(tracker.observe(0.45) == .press(-1))
    }

    @Test("A press made before the recentering lands still counts")
    func pressBeforeLanding() {
        var tracker = VolumeButtonTracker(level: 0.1)
        #expect(tracker.observe(0.05) == .press(-1))   // recentering asked here
        #expect(tracker.observe(0.0) == .press(-1))    // a quick second "−"
        #expect(tracker.observe(0.5) == .resynced)     // the recentering lands
    }

    @Test("A recentering iOS rounds to its grid is still not a press")
    func roundedLanding() {
        var tracker = VolumeButtonTracker(level: 0.85)
        #expect(tracker.observe(0.55) == .resynced)
    }

    @Test("No movement, no press")
    func noise() {
        var tracker = VolumeButtonTracker(level: 0.5)
        #expect(tracker.observe(0.5) == .none)
        #expect(tracker.observe(0.500_01) == .none)
    }

    @Test("Recenter only near an edge, where one button would stop registering")
    func recenterNearEdges() {
        #expect(VolumeButtonTracker(level: 0.1).needsRecentering)
        #expect(VolumeButtonTracker(level: 0.0).needsRecentering)
        #expect(VolumeButtonTracker(level: 0.9).needsRecentering)
        #expect(!VolumeButtonTracker(level: 0.2).needsRecentering)
        #expect(!VolumeButtonTracker(level: 0.5).needsRecentering)
        #expect(!VolumeButtonTracker(level: 0.8).needsRecentering)
    }

    @Test("The recentering never asks the slider for the value it believes it holds")
    func recenterTargetDiffersFromSlider() {
        #expect(VolumeButtonTracker.recenterTarget(from: 0.1, sliderValue: 0.1, previous: nil) == 0.5)
        let other = VolumeButtonTracker.recenterTarget(from: 0.9, sliderValue: 0.5, previous: nil)
        #expect(other != 0.5)
        #expect(other > VolumeButtonTracker.low && other < VolumeButtonTracker.high)
    }

    @Test("Every recentering target sits off both edges, and the targets are far apart")
    func recenterTargetsShape() {
        let targets = VolumeButtonTracker.recenterTargets
        for t in targets {
            #expect(t > VolumeButtonTracker.low && t < VolumeButtonTracker.high)
        }
        for a in targets { for b in targets where a != b {
            #expect(abs(a - b) > VolumeButtonTracker.maxPressJump)
        } }
    }

    /// The second review of 10/11/2026: a retry aimed 0.55 while 0.5 was still
    /// on its way, and when both landed, 0.5 → 0.55 read as a "+".
    @Test("Two recenterings landing one after the other never read as a press")
    func overlappingRecenterings() {
        let first = VolumeButtonTracker.recenterTarget(from: 0.05, sliderValue: 0.15, previous: nil)
        // Our own write moved the slider to `first` at once.
        let second = VolumeButtonTracker.recenterTarget(from: 0.05, sliderValue: first, previous: first)
        #expect(abs(second - first) > VolumeButtonTracker.maxPressJump)

        var tracker = VolumeButtonTracker(level: 0.15)
        #expect(tracker.observe(0.1) == .press(-1))
        #expect(tracker.observe(0.05) == .press(-1))
        #expect(tracker.observe(first) == .resynced)
        #expect(tracker.observe(second) == .resynced)
    }

    /// The final review of 10/11/2026: with the slider still believing 0.5,
    /// the fallback 0.3 was picked from 0.15 — a 0.15 jump, read as a "+".
    @Test("A recentering always lands farther than a press from where it starts")
    func recenterFarFromTheLevel() {
        for start: Float in [0, 0.05, 0.1, 0.15, 0.1875, 0.85, 0.9, 0.95, 1] {
            for slider: Float in [0.5, 0.3, 0.7, start] {
                let target = VolumeButtonTracker.recenterTarget(from: start, sliderValue: slider, previous: nil)
                var tracker = VolumeButtonTracker(level: start)
                #expect(tracker.observe(target) == .resynced, "from \(start), slider \(slider) → \(target)")
            }
        }
    }

    @Test("An uneven step, as measured (0.55 → 0.65), is still one press")
    func unevenStep() {
        var tracker = VolumeButtonTracker(level: 0.55)
        #expect(tracker.observe(0.65) == .press(1))
    }
}
