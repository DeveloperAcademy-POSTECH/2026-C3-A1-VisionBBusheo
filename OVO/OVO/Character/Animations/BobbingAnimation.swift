import RealityKit

extension CharacterController {
    func startBobbing() {
        guard let bobbingPivot else {
            print("BobbingAnimation: bobbingPivot이 연결되지 않았습니다.")
            return
        }

        if let bobbingController {
            let currentPosition = bobbingPivot.position
            bobbingController.stop()
            self.bobbingController = nil
            bobbingPivot.position = currentPosition
        }

        let currentPosition = clampedBobbingPosition(bobbingPivot.position)
        bobbingPivot.position = currentPosition

        let nextPosition = nextBobbingTarget(from: currentPosition)

        var bobbingAnimation = FromToByAnimation<Transform>(
            name: "bobbing",
            from: .init(
                scale: .init(repeating: 1),
                rotation: bobbingPivot.transform.rotation,
                translation: currentPosition
            ),
            to: .init(
                scale: .init(repeating: 1),
                rotation: bobbingPivot.transform.rotation,
                translation: nextPosition
            ),
            duration: AnimationConfig.bobbingDuration,
            timing: .easeInOut,
            bindTarget: .transform
        )

        bobbingAnimation.repeatMode = .autoReverse

        guard let resource = try? AnimationResource.generate(
            with: bobbingAnimation
        ) else {
            print("BobbingAnimation: bobbing animation resource 생성 실패")
            return
        }

        bobbingController = bobbingPivot.playAnimation(resource.repeat())
        print("[Bobbing]: start")
    }

    func pauseBobbing() {
        bobbingController?.pause()
        print("[Bobbing]: pause")
    }

    func stopBobbingForInterrupt() {
        bobbingController?.stop()
        bobbingController = nil
        print("[Bobbing]: interrupt stop")
    }

    func resetBobbing() {
        bobbingController?.stop()
        bobbingController = nil
        bobbingPivot?.position = .zero
        print("[Bobbing]: reset")
    }

    private func clampedBobbingPosition(_ position: SIMD3<Float>) -> SIMD3<Float> {
        [
            0,
            min(
                max(position.y, -AnimationConfig.bobbingAmplitude),
                AnimationConfig.bobbingAmplitude
            ),
            0
        ]
    }

    private func nextBobbingTarget(from position: SIMD3<Float>) -> SIMD3<Float> {
        let targetY: Float

        if position.y >= 0 {
            targetY = -AnimationConfig.bobbingAmplitude
        } else {
            targetY = AnimationConfig.bobbingAmplitude
        }

        return [
            0,
            targetY,
            0
        ]
    }

}
