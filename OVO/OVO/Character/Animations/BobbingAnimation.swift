import RealityKit

extension CharacterController {
    func startBobbing() {
        guard let bobbingPivot else {
            print("BobbingAnimation: bobbingPivot이 연결되지 않았습니다.")
            return
        }

        resetBobbing()

        var bobbingAnimation = FromToByAnimation<Transform>(
            name: "bobbing",
            from: .init(
                translation: [
                    0,
                    -SceneConfig.bobbingAmplitude,
                    0
                ]
            ),
            to: .init(
                translation: [
                    0,
                    SceneConfig.bobbingAmplitude,
                    0
                ]
            ),
            duration: SceneConfig.bobbingDuration,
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
    }

    func pauseBobbing() {
        bobbingController?.pause()
    }

    func resetBobbing() {
        bobbingController?.stop()
        bobbingController = nil
        bobbingPivot?.position = .zero
    }
}
