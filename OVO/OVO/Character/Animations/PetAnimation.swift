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
        startPettingAnimation(for: .right, isDebugPreview: true)
    }

    func startPettingAnimation(
        for hand: HandSide,
        isDebugPreview: Bool = false
    ) {
        guard let yaruRoot else {
            print("PetAnimation: yaruRoot가 연결되지 않았습니다.")
            return
        }

        setPettingActive(true, for: hand)
        recordInteractionAndScheduleReturn()
        beginInteraction()

        if petTask != nil {
            return
        }

        interruptAppear()
        interruptYaruAction()
        stopTouchAnimationImmediately()
        interruptGlide()
        interruptPetAnimation(resetFlags: false)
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

            if isDebugPreview {
                await animatePetShakeLoop(
                    pose: pose,
                    body: body,
                    eyes: eyes,
                    opensEyesFromPressed: true,
                    maxDuration: AnimationConfig.petShakeDuration
                )
            } else {
                await animatePetShakeLoop(
                    pose: pose,
                    body: body,
                    eyes: eyes,
                    opensEyesFromPressed: true,
                    maxDuration: nil
                )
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

            setPettingActive(false, for: hand)
            restorePetPose()
            petTask = nil
            transition(to: .idle, force: true)
        }
    }

    func stopPettingAnimation(for hand: HandSide) {
        setPettingActive(false, for: hand)
    }

    func interruptPetAnimation() {
        interruptPetAnimation(resetFlags: true)
    }

    private func interruptPetAnimation(resetFlags: Bool) {
        petTask?.cancel()
        petTask = nil

        if resetFlags {
            isLeftHandPettingActive = false
            isRightHandPettingActive = false
        }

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

    private func animatePetShakeLoop(
        pose: PetAnimationPose,
        body: Entity?,
        eyes: Entity?,
        opensEyesFromPressed: Bool,
        maxDuration: TimeInterval?
    ) async {
        let frameDuration: UInt64 = 16_666_667
        let startTime = Date()
        let eyeOpenDuration = AnimationConfig.petShakeDuration * 0.22

        while !Task.isCancelled {
            let elapsed = Date().timeIntervalSince(startTime)

            if let maxDuration, elapsed >= maxDuration {
                break
            }

            if maxDuration == nil && !hasActivePettingHands {
                break
            }

            let normalizedProgress = Float(elapsed / AnimationConfig.petShakeDuration)
            let shakeAngle = sin(
                normalizedProgress * .pi * 2 * AnimationConfig.petShakeCycleCount
            ) * AnimationConfig.petShakeYawAngle

            guard let yaruRoot = self.yaruRoot else {
                return
            }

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
                if opensEyesFromPressed {
                    let eyeOpenProgress = Float(min(elapsed / eyeOpenDuration, 1))
                    nextEyes.scale = simd_mix(
                        pressedScale,
                        shakeScale,
                        SIMD3<Float>(repeating: eyeOpenProgress)
                    )
                } else {
                    nextEyes.scale = shakeScale
                }
                eyes.transform = nextEyes
            }

            do {
                try await Task.sleep(nanoseconds: frameDuration)
            } catch {
                return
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

    private var hasActivePettingHands: Bool {
        isLeftHandPettingActive || isRightHandPettingActive
    }

    private func setPettingActive(
        _ isActive: Bool,
        for hand: HandSide
    ) {
        switch hand {
        case .left:
            isLeftHandPettingActive = isActive
        case .right:
            isRightHandPettingActive = isActive
        }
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
