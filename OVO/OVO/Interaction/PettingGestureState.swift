import Foundation
import simd

enum PettingAxis {
    case horizontal
    case vertical
}

final class PettingGestureState {
    private var previousPosition: SIMD3<Float>?

    // 현재 추적 중인 쓰다듬기 축
    private var activeAxis: PettingAxis?

    // horizontal 쓰다듬기일 때 기준이 되는 수평 방향
    // world x만 보지 않고 xz 평면 방향을 저장함
    private var horizontalGestureDirection: SIMD2<Float>?

    private var previousDirection: Float = 0
    private var directionChangeCount = 0
    private var accumulatedMovement: Float = 0

    private var lastDetectedAt: Date?
    private var lastMeaningfulMovementAt: Date?

    private(set) var isPettingActive = false

    func reset(with currentPosition: SIMD3<Float>? = nil) {
        previousPosition = currentPosition
        activeAxis = nil
        horizontalGestureDirection = nil

        previousDirection = 0
        directionChangeCount = 0
        accumulatedMovement = 0
    }

    func resetAll(with currentPosition: SIMD3<Float>? = nil) {
        reset(with: currentPosition)

        lastDetectedAt = nil
        lastMeaningfulMovementAt = nil
        isPettingActive = false
    }

    func update(currentPosition: SIMD3<Float>) -> (axis: PettingAxis, intensity: Float)? {
        guard let previousPosition else {
            self.previousPosition = currentPosition
            return nil
        }

        let movement = currentPosition - previousPosition
        self.previousPosition = currentPosition

        let horizontalVector = SIMD2<Float>(movement.x, movement.z)
        let horizontalMagnitude = simd_length(horizontalVector)
        let verticalDelta = movement.y
        let verticalMagnitude = abs(verticalDelta)

        let selectedAxis = selectAxis(
            horizontalMagnitude: horizontalMagnitude,
            verticalMagnitude: verticalMagnitude
        )

        guard let selectedAxis else {
            return nil
        }

        let axisDelta: Float

        switch selectedAxis {
        case .horizontal:
            guard horizontalMagnitude >= SceneConfig.pettingMinimumFrameMovementDelta else {
                return nil
            }

            if horizontalGestureDirection == nil {
                horizontalGestureDirection = normalizedOrNil(horizontalVector)
            }

            guard let horizontalGestureDirection else {
                return nil
            }

            // 처음 움직인 수평 방향을 기준으로,
            // 반대 방향으로 움직이면 음수 값이 나옴
            axisDelta = simd_dot(horizontalVector, horizontalGestureDirection)

        case .vertical:
            guard verticalMagnitude >= SceneConfig.pettingMinimumFrameMovementDelta else {
                return nil
            }

            axisDelta = verticalDelta
        }

        lastMeaningfulMovementAt = Date()

        if activeAxis == nil {
            activeAxis = selectedAxis
        }

        // 축이 바뀌면 새로운 쓰다듬기 후보로 다시 시작
        if activeAxis != selectedAxis {
            activeAxis = selectedAxis

            if selectedAxis == .horizontal {
                horizontalGestureDirection = normalizedOrNil(horizontalVector)
            } else {
                horizontalGestureDirection = nil
            }

            previousDirection = 0
            directionChangeCount = 0
            accumulatedMovement = 0
        }

        let currentDirection: Float = axisDelta > 0 ? 1 : -1

        if previousDirection != 0,
           previousDirection != currentDirection {
            directionChangeCount += 1
        }

        previousDirection = currentDirection
        accumulatedMovement += abs(axisDelta)

        guard directionChangeCount >= SceneConfig.pettingDirectionChangeThreshold,
              accumulatedMovement >= SceneConfig.pettingMinimumTotalMovement,
              canDetectNow()
        else {
            return nil
        }

        lastDetectedAt = Date()
        isPettingActive = true

        let intensity = min(
            accumulatedMovement / SceneConfig.pettingIntensityReferenceMovement,
            1.0
        )

        let detectedAxis = selectedAxis

        // 한 번 감지 후 다음 감지를 위해 누적값만 초기화
        // isPettingActive는 유지해야 pettingEnded를 보낼 수 있음
        reset(with: currentPosition)

        return (detectedAxis, intensity)
    }

    func shouldSuppressTouch() -> Bool {
        guard let lastDetectedAt else {
            return false
        }

        return Date().timeIntervalSince(lastDetectedAt)
            < SceneConfig.pettingTouchSuppressionDuration
    }

    func hasRecentPettingMovement() -> Bool {
        guard let lastMeaningfulMovementAt else {
            return false
        }

        return Date().timeIntervalSince(lastMeaningfulMovementAt)
            < SceneConfig.pettingRecentMovementDuration
    }

    func shouldEndPetting() -> Bool {
        guard isPettingActive,
              let lastMeaningfulMovementAt
        else {
            return false
        }

        return Date().timeIntervalSince(lastMeaningfulMovementAt)
            >= SceneConfig.pettingEndGraceDuration
    }

    func markPettingEnded() {
        isPettingActive = false
        reset()
    }

    private func canDetectNow() -> Bool {
        guard let lastDetectedAt else {
            return true
        }

        return Date().timeIntervalSince(lastDetectedAt)
            >= SceneConfig.pettingEventCooldown
    }

    private func selectAxis(
        horizontalMagnitude: Float,
        verticalMagnitude: Float
    ) -> PettingAxis? {
        if horizontalMagnitude < SceneConfig.pettingMinimumFrameMovementDelta,
           verticalMagnitude < SceneConfig.pettingMinimumFrameMovementDelta {
            return nil
        }

        if horizontalMagnitude >= verticalMagnitude * SceneConfig.pettingAxisDominanceRatio {
            return .horizontal
        }

        if verticalMagnitude >= horizontalMagnitude * SceneConfig.pettingAxisDominanceRatio {
            return .vertical
        }

        // 애매하면 기존 축 유지
        return activeAxis
    }

    private func normalizedOrNil(_ vector: SIMD2<Float>) -> SIMD2<Float>? {
        let length = simd_length(vector)

        guard length > 0.000001 else {
            return nil
        }

        return vector / length
    }
}
