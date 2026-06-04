import Foundation
import RealityKit

extension CharacterController {
    func playAppearAnimation() {
        guard let character else {
            print("AppearAnimation: character가 연결되지 않았습니다.")
            return
        }

        let baseScale = SceneConfig.characterScale
        character.scale = .zero

        Task { @MainActor in
            await animateAppearScale(
                on: character,
                from: .zero,
                to: baseScale * 1.1,
                duration: 0.22
            )

            guard !Task.isCancelled else { return }

            await animateAppearScale(
                on: character,
                from: baseScale * 1.1,
                to: baseScale,
                duration: 0.12
            )
        }
    }

    private func animateAppearScale(
        on entity: Entity,
        from startScale: SIMD3<Float>,
        to endScale: SIMD3<Float>,
        duration: TimeInterval
    ) async {
        let frameCount = Swift.max(Int(duration * 60), 1)
        let frameDuration = UInt64((duration / Double(frameCount)) * 1_000_000_000)

        for frame in 1...frameCount {
            guard !Task.isCancelled else { return }

            let progress = Float(frame) / Float(frameCount)
            let easedProgress = smoothAppearStep(progress)
            entity.scale = startScale + ((endScale - startScale) * easedProgress)

            try? await Task.sleep(nanoseconds: frameDuration)
        }

        guard !Task.isCancelled else { return }
        entity.scale = endScale
    }

    private func smoothAppearStep(_ value: Float) -> Float {
        let clampedValue = min(max(value, 0), 1)
        return clampedValue * clampedValue * (3 - (2 * clampedValue))
    }
}
