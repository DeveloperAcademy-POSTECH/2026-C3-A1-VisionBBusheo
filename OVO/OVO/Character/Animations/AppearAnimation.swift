import Foundation
import RealityKit

extension CharacterController {
    func playAppearAnimation() {
        guard let character else {
            print("AppearAnimation: character가 연결되지 않았습니다.")
            return
        }

        interruptAppear()
        stopBobbingForInterrupt()
        motionRoot?.transform.rotation = simd_quatf(angle: 0, axis: [0, 1, 0])
        enableCharacterBillboard()

        let baseScale = SceneConfig.characterScale
        let finalPosition = SIMD3<Float>.zero
        let startPosition = finalPosition - [0, AnimationConfig.appearRiseHeight, 0]
        character.scale = .zero
        character.position = startPosition

        playAppearSound()
        playAppearConfettiEffect()

        appearTask = Task { @MainActor in
            await animateAppearTransform(
                on: character,
                fromScale: .zero,
                toScale: baseScale * 1.5,
                fromPosition: startPosition,
                toPosition: finalPosition,
                duration: AnimationConfig.appearGrowDuration
            )

            guard !Task.isCancelled else { return }

            await animateAppearTransform(
                on: character,
                fromScale: baseScale * 1.5,
                toScale: baseScale,
                fromPosition: finalPosition,
                toPosition: finalPosition,
                duration: AnimationConfig.appearSettleDuration
            )

            guard !Task.isCancelled else { return }

            appearTask = nil
            transition(to: .idle, force: true)
        }
    }

    func interruptAppear() {
        appearTask?.cancel()
        appearTask = nil
    }

    private func animateAppearTransform(
        on entity: Entity,
        fromScale startScale: SIMD3<Float>,
        toScale endScale: SIMD3<Float>,
        fromPosition startPosition: SIMD3<Float>,
        toPosition endPosition: SIMD3<Float>,
        duration: TimeInterval
    ) async {
        let frameCount = Swift.max(Int(duration * 60), 1)
        let frameDuration = UInt64((duration / Double(frameCount)) * 1_000_000_000)

        for frame in 1...frameCount {
            guard !Task.isCancelled else { return }

            let progress = Float(frame) / Float(frameCount)
            let easedProgress = smoothAppearStep(progress)
            entity.scale = startScale + ((endScale - startScale) * easedProgress)
            entity.position = startPosition + ((endPosition - startPosition) * easedProgress)

            try? await Task.sleep(nanoseconds: frameDuration)
        }

        guard !Task.isCancelled else { return }
        entity.scale = endScale
        entity.position = endPosition
    }

    private func smoothAppearStep(_ value: Float) -> Float {
        let clampedValue = min(max(value, 0), 1)
        return clampedValue * clampedValue * (3 - (2 * clampedValue))
    }
}
