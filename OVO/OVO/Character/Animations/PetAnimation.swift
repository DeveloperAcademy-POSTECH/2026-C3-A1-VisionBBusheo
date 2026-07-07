import Foundation
import RealityKit
import simd
import UIKit

struct PetAnimationPose {
    let yaruRootTransform: Transform
    let bodyTransform: Transform?
    let eyesTransform: Transform?
}

@MainActor
private final class PetTintRuntime {
    var originalMaterials: [ObjectIdentifier: [any RealityKit.Material]] = [:]
}

@MainActor
private var petTintRuntimes: [ObjectIdentifier: PetTintRuntime] = [:]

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

        if petTask != nil || isPetReleasePlaying {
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
        petLevel = 1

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
                    opensEyesFromPressed: false,
                    maxDuration: AnimationConfig.petShakeDuration
                )
            } else {
                await animatePetShakeLoop(
                    pose: pose,
                    body: body,
                    eyes: eyes,
                    opensEyesFromPressed: false,
                    maxDuration: nil
                )
            }

            // shake 루프가 취소로 끝났다면 복원은 인터럽트 측에서 이미 수행함
            guard !Task.isCancelled else {
                return
            }

            self.isPetReleasePlaying = true
            await animatePetRelease(
                level: petLevel,
                pose: pose,
                body: body,
                eyes: eyes
            )
            self.isPetReleasePlaying = false

            guard !Task.isCancelled else {
                return
            }

            setPettingActive(false, for: hand)
            restorePetPose()
            petTask = nil
            petReactionEndedAt = Date()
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
        guard !isPetReleasePlaying else {
            return
        }

        let wasPetting = petTask != nil

        petTask?.cancel()
        petTask = nil
        petLevel = 1

        if resetFlags {
            isLeftHandPettingActive = false
            isRightHandPettingActive = false
        }

        restorePetPose()

        if wasPetting {
            petReactionEndedAt = Date()
        }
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
        var lastLevel = 1

        while !Task.isCancelled {
            let elapsed = Date().timeIntervalSince(startTime)

            if let maxDuration, elapsed >= maxDuration {
                break
            }

            if maxDuration == nil && !hasActivePettingHands {
                break
            }

            let nextLevel = min(
                max(Int(floor(elapsed / AnimationConfig.petShakeDuration)) + 1, 1),
                AnimationConfig.petMaxLevel
            )

            if nextLevel > lastLevel {
                petLevel = nextLevel
                await playPetLevelUpFeedback(
                    pose: pose,
                    body: body,
                    eyes: eyes
                )
                lastLevel = nextLevel

                // await 재개 후 취소를 다시 확인해야 한다.
                // 인터럽트가 이 사이에 복원을 수행했다면, 아래에서
                // 눌린 스케일을 다시 기록해 짜부가 고착되는 것을 막는다
                guard !Task.isCancelled else {
                    return
                }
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
                    nextEyes.scale = shakeScale
                } else {
                    nextEyes.scale = pressedScale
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

    private func animatePetRelease(
        level: Int,
        pose: PetAnimationPose,
        body: Entity?,
        eyes: Entity?
    ) async {
        switch level {
        case 4...:
            playYaruActionSound(
                from: AnimationConfig.petLevel4ReleaseSoundNames,
                label: "pet-release-lv4"
            )
            await animatePetReleaseMotion(
                pose: pose,
                body: body,
                eyes: eyes,
                duration: AnimationConfig.petLevel4ReleaseDuration,
                jumpHeight: AnimationConfig.petLevel4ReleaseJumpHeight,
                extraRotation: { progress in
                    simd_quatf(
                        angle: -progress * .pi * 2 * AnimationConfig.petLevel4ReleaseBackflipTurns,
                        axis: [1, 0, 0]
                    )
                }
            )
        case 3:
            playYaruActionSound(
                from: AnimationConfig.petLevel3ReleaseSoundNames,
                label: "pet-release-lv3"
            )
            await animatePetReleaseMotion(
                pose: pose,
                body: body,
                eyes: eyes,
                duration: AnimationConfig.petLevel3ReleaseDuration,
                jumpHeight: AnimationConfig.petLevel3ReleaseJumpHeight,
                extraRotation: { progress in
                    simd_quatf(
                        angle: progress * .pi * 2 * AnimationConfig.petLevel3ReleaseSpinTurns,
                        axis: [0, 1, 0]
                    )
                }
            )
        case 2:
            playYaruActionSound(
                from: AnimationConfig.petLevel2ReleaseSoundNames,
                label: "pet-release-lv2"
            )
            await animatePetReleaseMotion(
                pose: pose,
                body: body,
                eyes: eyes,
                duration: AnimationConfig.petLevel2ReleaseDuration,
                jumpHeight: AnimationConfig.petLevel2ReleaseJumpHeight,
                extraRotation: { _ in simd_quatf(angle: 0, axis: [0, 1, 0]) }
            )
        default:
            await animatePetPhase(
                duration: AnimationConfig.petLevel1ReleaseDuration,
                fromPose: pose,
                body: body,
                eyes: eyes,
                bodyScale: SIMD3<Float>(repeating: 1),
                eyesScale: SIMD3<Float>(repeating: 1),
                yaruScale: SIMD3<Float>(repeating: 1),
                yaruOffsetY: 0
            )
        }
    }

    private func animatePetReleaseMotion(
        pose: PetAnimationPose,
        body: Entity?,
        eyes: Entity?,
        duration: TimeInterval,
        jumpHeight: Float,
        extraRotation: @escaping (Float) -> simd_quatf
    ) async {
        let startYaruTransform = yaruRoot?.transform ?? pose.yaruRootTransform
        let startBodyTransform = body?.transform ?? pose.bodyTransform
        let startEyesTransform = eyes?.transform ?? pose.eyesTransform

        await animatePet(duration: duration) { progress in
            guard let yaruRoot = self.yaruRoot else {
                return
            }

            let jumpProgress = sin(progress * .pi)
            let baseRotation = simd_slerp(
                startYaruTransform.rotation,
                pose.yaruRootTransform.rotation,
                progress
            )

            var nextYaru = startYaruTransform
            nextYaru.scale = simd_mix(
                startYaruTransform.scale,
                pose.yaruRootTransform.scale,
                SIMD3<Float>(repeating: progress)
            )
            nextYaru.translation = simd_mix(
                startYaruTransform.translation,
                pose.yaruRootTransform.translation,
                SIMD3<Float>(repeating: progress)
            ) + [0, jumpProgress * jumpHeight, 0]
            nextYaru.rotation = baseRotation * extraRotation(progress)
            yaruRoot.transform = nextYaru

            if let body, let startBodyTransform, let baseBodyTransform = pose.bodyTransform {
                var nextBody = startBodyTransform
                nextBody.scale = simd_mix(
                    startBodyTransform.scale,
                    baseBodyTransform.scale,
                    SIMD3<Float>(repeating: progress)
                )
                body.transform = nextBody
            }

            if let eyes, let startEyesTransform, let baseEyesTransform = pose.eyesTransform {
                var nextEyes = startEyesTransform
                nextEyes.scale = simd_mix(
                    startEyesTransform.scale,
                    baseEyesTransform.scale,
                    SIMD3<Float>(repeating: progress)
                )
                eyes.transform = nextEyes
            }
        }
    }

    private func restorePetPose() {
        guard let pose = petPose else {
            restorePetTint()
            return
        }

        yaruRoot?.transform = pose.yaruRootTransform

        if let bodyTransform = pose.bodyTransform {
            bodyEntity?.transform = bodyTransform
        }

        if let eyesTransform = pose.eyesTransform {
            eyesEntity?.transform = eyesTransform
        }

        // 캡처한 pose가 다른 애니메이션 도중의 오염된 transform일 수 있으므로,
        // 스케일만큼은 항상 connect 시점의 기준값으로 되돌린다
        restoreRestScales()

        restorePetTint()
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

    private func playPetLevelUpFeedback(
        pose: PetAnimationPose,
        body: Entity?,
        eyes: Entity?
    ) async {
        playYaruActionSound(
            from: petLevelUpSoundNames(for: petLevel),
            label: "pet-level-\(petLevel)"
        )

        let baseBodyTransform = body?.transform ?? pose.bodyTransform
        let baseEyesTransform = eyes?.transform ?? pose.eyesTransform

        await animatePet(duration: AnimationConfig.petLevelUpPopDuration) { progress in
            let popProgress = self.petLevelUpWave(progress)

            if let body, let baseBodyTransform {
                var nextBody = baseBodyTransform
                let popScale = SIMD3<Float>(
                    x: 1 + ((AnimationConfig.petLevelUpBodyPopScale.x - 1) * popProgress),
                    y: 1 + ((AnimationConfig.petLevelUpBodyPopScale.y - 1) * popProgress),
                    z: 1 + ((AnimationConfig.petLevelUpBodyPopScale.z - 1) * popProgress)
                )
                nextBody.scale = baseBodyTransform.scale * popScale
                body.transform = nextBody
            }

            if let eyes, let baseEyesTransform {
                var nextEyes = baseEyesTransform
                let popScale = SIMD3<Float>(
                    x: 1 + ((AnimationConfig.petLevelUpEyesPopScale.x - 1) * popProgress),
                    y: 1 + ((AnimationConfig.petLevelUpEyesPopScale.y - 1) * popProgress),
                    z: 1 + ((AnimationConfig.petLevelUpEyesPopScale.z - 1) * popProgress)
                )
                nextEyes.scale = baseEyesTransform.scale * popScale
                eyes.transform = nextEyes
            }

            self.applyPetTint(strength: AnimationConfig.petLevelUpTintStrength * popProgress)
        }

        restorePetTint()
    }

    private func petLevelUpSoundNames(for level: Int) -> [String] {
        switch level {
        case 4...:
            AnimationConfig.petLevel4UpSoundNames
        case 3:
            AnimationConfig.petLevel3UpSoundNames
        default:
            AnimationConfig.petLevel2UpSoundNames
        }
    }

    private func petLevelUpWave(_ progress: Float) -> Float {
        let clamped = min(max(progress, 0), 1)
        return sin(clamped * .pi)
    }

    private func applyPetTint(strength: Float) {
        guard let character, strength > 0 else { return }

        let runtime = petTintRuntime()
        let tintColor = UIColor(
            red: CGFloat(AnimationConfig.petLevelUpTintColor.x),
            green: CGFloat(AnimationConfig.petLevelUpTintColor.y),
            blue: CGFloat(AnimationConfig.petLevelUpTintColor.z),
            alpha: CGFloat(AnimationConfig.petLevelUpTintColor.w)
        )

        for modelEntity in petModelEntities(under: character) {
            guard !isPetEyeEntity(modelEntity) else { continue }
            guard let originalMaterials = modelEntity.model?.materials else { continue }

            let key = ObjectIdentifier(modelEntity)
            if runtime.originalMaterials[key] == nil {
                runtime.originalMaterials[key] = originalMaterials
            }

            modelEntity.model?.materials = originalMaterials.map { material in
                petTintedMaterial(
                    from: material,
                    tintColor: tintColor,
                    strength: strength
                )
            }
        }
    }

    private func restorePetTint() {
        let runtime = petTintRuntime()

        for (key, materials) in runtime.originalMaterials {
            guard let modelEntity = petModelEntities(under: character).first(where: { ObjectIdentifier($0) == key }) else {
                continue
            }
            modelEntity.model?.materials = materials
        }

        runtime.originalMaterials.removeAll()
    }

    private func petTintRuntime() -> PetTintRuntime {
        let id = ObjectIdentifier(self)

        if let runtime = petTintRuntimes[id] {
            return runtime
        }

        let runtime = PetTintRuntime()
        petTintRuntimes[id] = runtime
        return runtime
    }

    private func petTintedMaterial(
        from material: any RealityKit.Material,
        tintColor: UIColor,
        strength: Float
    ) -> any RealityKit.Material {
        let clampedStrength = max(0, min(CGFloat(strength), 1))
        let blendedTint = petBlendedTintColor(
            tintColor: tintColor,
            strength: clampedStrength
        )

        if var simpleMaterial = material as? SimpleMaterial {
            simpleMaterial.color = .init(tint: blendedTint)
            return simpleMaterial
        }

        if var physicallyBasedMaterial = material as? PhysicallyBasedMaterial {
            physicallyBasedMaterial.baseColor = .init(tint: blendedTint)
            return physicallyBasedMaterial
        }

        if var unlitMaterial = material as? UnlitMaterial {
            unlitMaterial.color = .init(tint: blendedTint)
            return unlitMaterial
        }

        return material
    }

    private func petBlendedTintColor(
        tintColor: UIColor,
        strength: CGFloat
    ) -> UIColor {
        var red: CGFloat = 1
        var green: CGFloat = 1
        var blue: CGFloat = 1
        var alpha: CGFloat = 1

        guard tintColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha) else {
            return UIColor(white: 1, alpha: 1)
        }

        return UIColor(
            red: 1 - ((1 - red) * strength),
            green: 1 - ((1 - green) * strength),
            blue: 1 - ((1 - blue) * strength),
            alpha: 1
        )
    }

    private func petModelEntities(under entity: Entity?) -> [ModelEntity] {
        guard let entity else { return [] }

        var result: [ModelEntity] = []

        if let modelEntity = entity as? ModelEntity {
            result.append(modelEntity)
        }

        for child in entity.children {
            result.append(contentsOf: petModelEntities(under: child))
        }

        return result
    }

    private func isPetEyeEntity(_ entity: Entity) -> Bool {
        if let eyesEntity, entity === eyesEntity || hasAncestor(entity, matching: eyesEntity) {
            return true
        }

        let name = entity.name.lowercased()
        return name.contains("eye")
            || name.contains("eyes")
            || name.contains("pupil")
            || name.contains("iris")
    }

    private func hasAncestor(_ entity: Entity, matching ancestor: Entity) -> Bool {
        var current = entity.parent

        while let node = current {
            if node === ancestor {
                return true
            }
            current = node.parent
        }

        return false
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
