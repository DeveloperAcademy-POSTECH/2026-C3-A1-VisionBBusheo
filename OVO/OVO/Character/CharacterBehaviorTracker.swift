import Foundation

final class CharacterBehaviorTracker {
    private var lastTouchActionAt: Date?
    private var touchSequenceCount = 0

    private(set) var lastInteractionAt: Date?

    func recordInteraction(now: Date = Date()) {
        lastInteractionAt = now
    }

    func nextTouchAction(
        now: Date = Date(),
        selector: YaruActionSelector = YaruActionSelector()
    ) -> YaruAction {
        recordInteraction(now: now)
        resetExpiredTouchSequenceIfNeeded(now: now)

        touchSequenceCount += 1
        let touchNumber = touchSequenceCount
        let action = selector.selectTouchSequenceAction(touchNumber: touchNumber)
        lastTouchActionAt = now

        if touchNumber >= AnimationConfig.touchSequenceResetCount {
            resetTouchSequence()
        }

        return action
    }

    func resetTouchSequence() {
        lastTouchActionAt = nil
        touchSequenceCount = 0
    }

    private func resetExpiredTouchSequenceIfNeeded(now: Date) {
        guard let lastTouchActionAt else {
            return
        }

        if now.timeIntervalSince(lastTouchActionAt) > AnimationConfig.touchSequenceContinueDuration {
            resetTouchSequence()
        }
    }
}
