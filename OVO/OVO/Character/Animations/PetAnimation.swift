import Foundation
import RealityKit
import simd

struct PetAnimationPose {
    let yaruRootTransform: Transform
    let bodyTransform: Transform?
    let eyesTransform: Transform?
}

extension CharacterController {
    func playPetAnimation() {
        guard let yaruRoot else {
            print("PetAnimation: yaruRoot가 연결되지 않았습니다.")
            return
        }

        recordInteractionAndScheduleReturn()
        beginInteraction()

        interruptAppear()
        stopTouchAnimationImmediately()
        interruptGlide()
        interruptPetAnimation()
        stopBobbingForInterrupt()
        enableCharacterBillboard()
        transition(to: .petting, force: true)
        playYaruActionSound(
            from: AnimationConfig.petSoundNames,
            label: "pet"
        )

        let body = bodyEntity ?? character?.findEntity(named: AnimationConfig.petBodyEntityName)
        let eyes = eyesEntity ?? character?.findEntity(named: AnimationConfig.petEyesEntityName)
        bodyEntity = body
        eyesEntity = eyes

        let pose = PetAnimationPose(
            yaruRootTransform: yaruRoot.transform,
            bodyTransform: body?.transform,
            eyesTransform: eyes?.transform
        )

        petPose = pose

        petTask = Task { @MainActor in
            await animatePetPhase(
                duration: AnimationConfig.petSquashDuration,
                fromPose: pose,
                body: body,
                eyes: eyes,
                bodyScale: AnimationConfig.petBodyPressedScale,
                eyesScale: AnimationConfig.petEyesPressedScale,
                yaruScale: AnimationConfig.petYaruPressedScale,
                yaruOffsetY: AnimationConfig.petYaruPressedOffsetY
            )

            guard !Task.isCancelled else {
                return
            }

            await animatePetShake(
                pose: pose,
                body: body,
                eyes: eyes
            )

            guard !Task.isCancelled else {
                return
            }

            await animatePetPhase(
                duration: AnimationConfig.petReleaseDuration,
                fromPose: pose,
                body: body,
                eyes: eyes,
                bodyScale: SIMD3<Float>(repeating: 1),
                eyesScale: SIMD3<Float>(repeating: 1),
                yaruScale: SIMD3<Float>(repeating: 1),
                yaruOffsetY: 0
            )

            guard !Task.isCancelled else {
                return
            }

            restorePetPose()
            petTask = nil
            transition(to: .idle, force: true)
        }
    }

    func interruptPetAnimation() {
        petTask?.cancel()
        petTask = nil
        restorePetPose()
    }

    private func animatePetPhase(
        duration: TimeInterval,
        fromPose pose: PetAnimationPose,
        body: Entity?,
        eyes: Entity?,
        bodyScale: SIMD3<Float>,
        eyesScale: SIMD3<Float>,
        yaruScale: SIMD3<Float>,
        yaruOffsetY: Float
    ) async {
        let startYaruTransform = yaruRoot?.transform ?? pose.yaruRootTransform
        let startBodyTransform = body?.transform ?? pose.bodyTransform
        let startEyesTransform = eyes?.transform ?? pose.eyesTransform

        await animatePet(duration: duration) { progress in
            guard let yaruRoot = self.yaruRoot else {
                return
            }

            var nextYaru = startYaruTransform
            nextYaru.scale = simd_mix(
                startYaruTransform.scale,
                pose.yaruRootTransform.scale * yaruScale,
                SIMD3<Float>(repeating: progress)
            )
            nextYaru.translation = simd_mix(
                startYaruTransform.translation,
                pose.yaruRootTransform.translation + [0, yaruOffsetY, 0],
                SIMD3<Float>(repeating: progress)
            )
            yaruRoot.transform = nextYaru

            if let body, let startBodyTransform, let baseBodyTransform = pose.bodyTransform {
                var nextBody = startBodyTransform
                nextBody.scale = simd_mix(
                    startBodyTransform.scale,
                    baseBodyTransform.scale * bodyScale,
                    SIMD3<Float>(repeating: progress)
                )
                body.transform = nextBody
            }

            if let eyes, let startEyesTransform, let baseEyesTransform = pose.eyesTransform {
                var nextEyes = startEyesTransform
                nextEyes.scale = simd_mix(
                    startEyesTransform.scale,
                    baseEyesTransform.scale * eyesScale,
                    SIMD3<Float>(repeating: progress)
                )
                eyes.transform = nextEyes
            }
        }
    }

    private func animatePet(
        duration: TimeInterval,
        update: @escaping (Float) -> Void
    ) async {
        let frameDuration: UInt64 = 16_666_667
        let startTime = Date()

        while !Task.isCancelled {
            let elapsed = Date().timeIntervalSince(startTime)
            let progress = easedPetProgress(progressForPet(elapsed: elapsed, duration: duration))

            update(Float(progress))

            guard progress < 1 else {
                break
            }

            do {
                try await Task.sleep(nanoseconds: frameDuration)
            } catch {
                return
            }
        }
    }

    private func animatePetShake(
        pose: PetAnimationPose,
        body: Entity?,
        eyes: Entity?
    ) async {
        await animatePet(duration: AnimationConfig.petShakeDuration) { progress in
            guard let yaruRoot = self.yaruRoot else {
                return
            }

            let shakeAngle = sin(
                progress * .pi * 2 * AnimationConfig.petShakeCycleCount
            ) * AnimationConfig.petShakeYawAngle

            var nextYaru = pose.yaruRootTransform
            nextYaru.scale = pose.yaruRootTransform.scale * AnimationConfig.petYaruPressedScale
            nextYaru.translation = pose.yaruRootTransform.translation + [0, AnimationConfig.petYaruPressedOffsetY, 0]
            nextYaru.rotation = pose.yaruRootTransform.rotation * simd_quatf(
                angle: shakeAngle,
                axis: [0, 1, 0]
            )
            yaruRoot.transform = nextYaru

            if let body, let baseBodyTransform = pose.bodyTransform {
                var nextBody = baseBodyTransform
                nextBody.scale = baseBodyTransform.scale * AnimationConfig.petBodyPressedScale
                body.transform = nextBody
            }

            if let eyes, let baseEyesTransform = pose.eyesTransform {
                var nextEyes = baseEyesTransform
                let pressedScale = baseEyesTransform.scale * AnimationConfig.petEyesPressedScale
                let shakeScale = baseEyesTransform.scale * AnimationConfig.petEyesShakeScale
                let eyeOpenProgress = min(progress / 0.22, 1)
                nextEyes.scale = simd_mix(
                    pressedScale,
                    shakeScale,
                    SIMD3<Float>(repeating: eyeOpenProgress)
                )
                eyes.transform = nextEyes
            }
        }
    }

    private func restorePetPose() {
        guard let pose = petPose else {
            return
        }

        yaruRoot?.transform = pose.yaruRootTransform

        if let bodyTransform = pose.bodyTransform {
            bodyEntity?.transform = bodyTransform
        }

        if let eyesTransform = pose.eyesTransform {
            eyesEntity?.transform = eyesTransform
        }

        petPose = nil
    }

    private func progressForPet(
        elapsed: TimeInterval,
        duration: TimeInterval
    ) -> Double {
        guard duration > 0 else {
            return 1
        }

        return min(max(elapsed / duration, 0), 1)
    }

    private func easedPetProgress(_ value: Double) -> Double {
        value * value * (3 - (2 * value))
    }
}
