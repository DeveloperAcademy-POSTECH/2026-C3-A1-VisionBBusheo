import Foundation
import simd

enum PettingAxis {
    case horizontal
    case vertical
}

final class PettingGestureState {
    private var previousPosition: SIMD3<Float>?

    private var activeAxis: PettingAxis?

    // horizontal일 때, 처음 움직인 수평 방향을 기준선으로 저장
    private var horizontalGestureDirection: SIMD2<Float>?

    private var previousDirection: Float = 0
    private var directionChangeCount = 0
    private var accumulatedMovement: Float = 0

    private var lastDetectedAt: Date?
    private var lastMeaningfulMovementAt: Date?

    func reset(with currentPosition: SIMD3<Float>? = nil) {
        previousPosition = currentPosition
        activeAxis = nil
        horizontalGestureDirection = nil
        previousDirection = 0
        directionChangeCount = 0
        accumulatedMovement = 0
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

        let selectedAxis: PettingAxis

        if horizontalMagnitude >= verticalMagnitude * SceneConfig.pettingAxisDominanceRatio {
            selectedAxis = .horizontal
        } else if verticalMagnitude >= horizontalMagnitude * SceneConfig.pettingAxisDominanceRatio {
            selectedAxis = .vertical
        } else {
            // 애매하면 이전 축을 유지
            selectedAxis = activeAxis ?? .horizontal
        }

        let axisDelta: Float

        switch selectedAxis {
        case .horizontal:
            guard horizontalMagnitude >= SceneConfig.pettingMinimumFrameMovementDelta else {
                return nil
            }

            if horizontalGestureDirection == nil {
                horizontalGestureDirection = simd_normalize(horizontalVector)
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

        // horizontal <-> vertical이 바뀌면 새 제스처로 다시 시작
        if activeAxis != selectedAxis {
            activeAxis = selectedAxis
            horizontalGestureDirection = selectedAxis == .horizontal
                ? simd_normalize(horizontalVector)
                : nil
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

        let intensity = min(
            accumulatedMovement / SceneConfig.pettingIntensityReferenceMovement,
            1.0
        )

        let detectedAxis = selectedAxis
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

    private func canDetectNow() -> Bool {
        guard let lastDetectedAt else {
            return true
        }

        return Date().timeIntervalSince(lastDetectedAt)
            >= SceneConfig.pettingEventCooldown
    }
}
