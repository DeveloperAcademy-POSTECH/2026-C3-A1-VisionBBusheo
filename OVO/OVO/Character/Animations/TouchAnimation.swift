import Foundation
import RealityKit
import UIKit
import simd

enum TouchAnimationVariant: String, CaseIterable, Identifiable {
    case reaction = "1"
    case pulse = "2"
    case jumpSpin = "3"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .reaction:
            "1: Red Shake"
        case .pulse:
            "2: Pulse"
        case .jumpSpin:
            "3: Jump Spin"
        }
    }
}

@MainActor
private final class TouchAnimationRuntime {
    var task: Task<Void, Never>?
    var lookTask: Task<Void, Never>?
    var guaranteeTask: Task<Void, Never>?
    var scaleController: AnimationPlaybackController?
    var shakeController: AnimationPlaybackController?
    var tintEntity: ModelEntity?
    var originalMaterials: [ObjectIdentifier: [any RealityKit.Material]] = [:]
    var baseScale: SIMD3<Float>?
    var baseCharacterOrientation: simd_quatf?
    var baseMotionRootOrientation: simd_quatf?
    var centerPosition: SIMD3<Float>?
    var isTouching = false
    var isGuaranteeingCycle = false
    var shouldReleaseAfterCycle = false
}

@MainActor
private var touchAnimationRuntimes: [ObjectIdentifier: TouchAnimationRuntime] = [:]

extension CharacterController {
    func playTouchAnimation(variant: TouchAnimationVariant = .reaction) {
        guard let character else {
            print("TouchAnimation: character가 연결되지 않았습니다.")
            return
        }

        let runtime = touchRuntime()
        runtime.isTouching = true
        runtime.shouldReleaseAfterCycle = false

        if runtime.isGuaranteeingCycle {
            print("[Touch]: 터치 1회 보장 중, 현재 애니메이션 유지")
            return
        }

        interruptAppear()
        prepareTouchAnimation()

        runtime.baseScale = runtime.baseScale ?? character.scale
        runtime.baseCharacterOrientation = runtime.baseCharacterOrientation ?? character.orientation
        runtime.baseMotionRootOrientation = motionRoot?.orientation
        runtime.isTouching = true
        runtime.isGuaranteeingCycle = true
        runtime.shouldReleaseAfterCycle = false

        transition(to: .touched, force: true)
        playRandomTouchStartSound()

        runtime.lookTask = Task { @MainActor in
            await self.lookAtUserBeforeTouch()
            guard !Task.isCancelled else { return }
            self.touchRuntime().baseMotionRootOrientation = self.motionRoot?.orientation
        }

        switch variant {
        case .reaction:
            playReactionTouchAnimation()
        case .pulse:
            playPulseTouchAnimation()
        case .jumpSpin:
            playJumpSpinTouchAnimation()
        }

        runtime.guaranteeTask = Task { @MainActor in
            let duration = self.guaranteedTouchCycleDuration(for: variant)
            try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            guard !Task.isCancelled else { return }

            let runtime = self.touchRuntime()
            runtime.isGuaranteeingCycle = false
            runtime.guaranteeTask = nil

            if runtime.shouldReleaseAfterCycle || !runtime.isTouching {
                self.finishTouchReleaseAnimation()
            }
        }

        print("[Touch]: 터치 반응 시작 variant \(variant.rawValue)")
    }

    func releaseTouchAnimation() {
        guard let character else {
            print("TouchAnimation: character가 연결되지 않았습니다.")
            return
        }

        let runtime = touchRuntime()
        runtime.isTouching = false

        if runtime.isGuaranteeingCycle {
            runtime.shouldReleaseAfterCycle = true
            print("[Touch]: 터치 해제 감지, 1회 재생 완료 후 복귀 예정")
            return
        }

        finishTouchReleaseAnimation(character: character)
    }

    private func finishTouchReleaseAnimation(character existingCharacter: Entity? = nil) {
        guard let character = existingCharacter ?? character else {
            print("TouchAnimation: character가 연결되지 않았습니다.")
            return
        }

        let runtime = touchRuntime()
        runtime.isTouching = false
        runtime.isGuaranteeingCycle = false
        runtime.shouldReleaseAfterCycle = false
        runtime.guaranteeTask?.cancel()
        runtime.guaranteeTask = nil
        runtime.lookTask?.cancel()
        runtime.lookTask = nil
        runtime.task?.cancel()
        runtime.task = nil
        runtime.scaleController?.stop()
        runtime.scaleController = nil
        stopTouchShake(resetPosition: true)

        let baseScale = runtime.baseScale ?? SceneConfig.characterScale
        let startScale = safeTouchScale(character.scale, fallback: baseScale)
        let startPosition = motionRoot?.position
        let endPosition = runtime.centerPosition ?? motionRoot?.position
        let startOrientation = character.orientation
        let endOrientation = runtime.baseCharacterOrientation ?? character.orientation
        let startRootOrientation = motionRoot?.orientation
        let endRootOrientation = runtime.baseMotionRootOrientation ?? motionRoot?.orientation

        runtime.task = playTouchReturnAnimation(
            fromScale: startScale,
            toScale: baseScale,
            fromPosition: startPosition,
            toPosition: endPosition,
            fromOrientation: startOrientation,
            toOrientation: endOrientation,
            fromRootOrientation: startRootOrientation,
            toRootOrientation: endRootOrientation,
            duration: 1.0
        ) {
            self.restoreTouchAppearance()
            self.transition(to: .idle, force: true)
        }

        print("[Touch]: 터치 해제, 원래 상태로 복귀")
    }

    func stopTouchAnimationImmediately(restoreAppearance: Bool = true) {
        let runtime = touchRuntime()
        runtime.isTouching = false
        runtime.isGuaranteeingCycle = false
        runtime.shouldReleaseAfterCycle = false
        runtime.guaranteeTask?.cancel()
        runtime.guaranteeTask = nil
        runtime.lookTask?.cancel()
        runtime.lookTask = nil
        runtime.task?.cancel()
        runtime.task = nil
        runtime.scaleController?.stop()
        runtime.scaleController = nil
        stopTouchShake(resetPosition: true)

        if let baseScale = runtime.baseScale {
            character?.scale = baseScale
        }

        if let baseCharacterOrientation = runtime.baseCharacterOrientation {
            character?.orientation = baseCharacterOrientation
        }

        if let baseMotionRootOrientation = runtime.baseMotionRootOrientation {
            motionRoot?.orientation = baseMotionRootOrientation
        }

        if restoreAppearance {
            restoreTouchAppearance()
        }
    }

    private func prepareTouchAnimation() {
        let runtime = touchRuntime()
        runtime.isGuaranteeingCycle = false
        runtime.shouldReleaseAfterCycle = false
        runtime.guaranteeTask?.cancel()
        runtime.guaranteeTask = nil
        runtime.lookTask?.cancel()
        runtime.lookTask = nil
        runtime.task?.cancel()
        runtime.task = nil
        runtime.scaleController?.stop()
        runtime.scaleController = nil

        interruptGlide()
        stopTouchShake(resetPosition: true)
        character?.components.remove(BillboardComponent.self)
    }

    private func guaranteedTouchCycleDuration(for variant: TouchAnimationVariant) -> TimeInterval {
        switch variant {
        case .reaction:
            0.6
        case .pulse:
            0.75
        case .jumpSpin:
            0.82
        }
    }

    private func lookAtUserBeforeTouch() async {
        guard let motionRoot else {
            return
        }

        let startOrientation = motionRoot.orientation
        let targetOrientation = touchLookRotation(
            from: motionRoot.position(relativeTo: nil),
            to: AnimationConfig.userLookAtPosition
        )

        await animateTouchRootOrientation(
            from: startOrientation,
            to: targetOrientation,
            duration: AnimationConfig.touchLookAtUserDuration
        )
    }

    private func touchLookRotation(
        from startPosition: SIMD3<Float>,
        to targetPosition: SIMD3<Float>
    ) -> simd_quatf {
        let dummy = Entity()
        dummy.look(
            at: targetPosition,
            from: startPosition,
            relativeTo: nil
        )

        let ovoForwardCorrection = simd_quatf(
            angle: .pi,
            axis: [0, 1, 0]
        )

        dummy.removeFromParent()
        return dummy.transform.rotation * ovoForwardCorrection
    }

    private func animateTouchRootOrientation(
        from startOrientation: simd_quatf,
        to endOrientation: simd_quatf,
        duration: TimeInterval
    ) async {
        guard let motionRoot else {
            return
        }

        let frameCount = Swift.max(Int(duration * 60), 1)
        let frameDuration = UInt64((duration / Double(frameCount)) * 1_000_000_000)

        for frame in 1...frameCount {
            guard !Task.isCancelled else { return }

            let progress = Float(frame) / Float(frameCount)
            let easedProgress = smoothTouchStep(progress)
            motionRoot.orientation = simd_slerp(
                startOrientation,
                endOrientation,
                easedProgress
            )

            try? await Task.sleep(nanoseconds: frameDuration)
        }

        guard !Task.isCancelled else { return }
        motionRoot.orientation = endOrientation
    }

    private func playReactionTouchAnimation() {
        guard let character else { return }

        let runtime = touchRuntime()
        let baseScale = runtime.baseScale ?? character.scale
        let targetScale = baseScale * 1.2

        applyTouchTint()
        runtime.task = playTouchScaleAnimation(
            from: safeTouchScale(character.scale, fallback: baseScale),
            to: targetScale,
            duration: 0.1
        ) {
            self.startTouchShake()
        }
    }

    private func playPulseTouchAnimation() {
        guard let character else { return }

        let runtime = touchRuntime()
        let baseScale = runtime.baseScale ?? character.scale
        let lowScale = baseScale * 1.4
        let highScale = baseScale * 1.8
        let startScale = safeTouchScale(character.scale, fallback: baseScale)

        runtime.task = Task { @MainActor in
            await self.animateTouchScale(from: startScale, to: lowScale, duration: 0.1)
            guard !Task.isCancelled else { return }

            var isGrowing = true
            while !Task.isCancelled {
                let fromScale = isGrowing ? lowScale : highScale
                let toScale = isGrowing ? highScale : lowScale
                await self.animateTouchScale(from: fromScale, to: toScale, duration: 0.32)
                isGrowing.toggle()
            }
        }
    }

    private func playJumpSpinTouchAnimation() {
        guard let character, let motionRoot else { return }

        let runtime = touchRuntime()
        let baseScale = runtime.baseScale ?? character.scale
        let startScale = safeTouchScale(character.scale, fallback: baseScale)
        let center = motionRoot.position
        let baseRootOrientation = runtime.baseMotionRootOrientation ?? motionRoot.orientation

        runtime.centerPosition = center
        runtime.task = Task { @MainActor in
            await self.animateTouchScale(from: startScale, to: baseScale * 1.2, duration: 0.1)
            guard !Task.isCancelled else { return }

            while !Task.isCancelled {
                await self.animateTouchJumpSpin(
                    center: center,
                    baseRootOrientation: baseRootOrientation,
                    jumpHeight: 0.08,
                    duration: 0.72
                )
            }
        }
    }

    private func playTouchScaleAnimation(
        from startScale: SIMD3<Float>,
        to endScale: SIMD3<Float>,
        duration: TimeInterval,
        completion: @escaping @MainActor () -> Void
    ) -> Task<Void, Never> {
        Task { @MainActor in
            await self.animateTouchScale(from: startScale, to: endScale, duration: duration)
            guard !Task.isCancelled else { return }
            completion()
        }
    }

    private func playTouchReturnAnimation(
        fromScale startScale: SIMD3<Float>,
        toScale endScale: SIMD3<Float>,
        fromPosition startPosition: SIMD3<Float>?,
        toPosition endPosition: SIMD3<Float>?,
        fromOrientation startOrientation: simd_quatf,
        toOrientation endOrientation: simd_quatf,
        fromRootOrientation startRootOrientation: simd_quatf?,
        toRootOrientation endRootOrientation: simd_quatf?,
        duration: TimeInterval,
        completion: @escaping @MainActor () -> Void
    ) -> Task<Void, Never> {
        Task { @MainActor in
            let frameCount = Swift.max(Int(duration * 60), 1)
            let frameDuration = UInt64((duration / Double(frameCount)) * 1_000_000_000)

            for frame in 1...frameCount {
                guard !Task.isCancelled else { return }

                let progress = Float(frame) / Float(frameCount)
                let easedProgress = smoothTouchStep(progress)

                character?.scale = startScale + ((endScale - startScale) * easedProgress)

                if let startPosition, let endPosition {
                    motionRoot?.position = startPosition + ((endPosition - startPosition) * easedProgress)
                }

                character?.orientation = simd_slerp(startOrientation, endOrientation, easedProgress)
                if let startRootOrientation, let endRootOrientation {
                    motionRoot?.orientation = simd_slerp(startRootOrientation, endRootOrientation, easedProgress)
                }

                try? await Task.sleep(nanoseconds: frameDuration)
            }

            guard !Task.isCancelled else { return }
            character?.scale = endScale
            if let endPosition {
                motionRoot?.position = endPosition
            }
            character?.orientation = endOrientation
            if let endRootOrientation {
                motionRoot?.orientation = endRootOrientation
            }
            completion()
        }
    }

    private func animateTouchScale(
        from startScale: SIMD3<Float>,
        to endScale: SIMD3<Float>,
        duration: TimeInterval
    ) async {
        guard let character else { return }

        let frameCount = Swift.max(Int(duration * 60), 1)
        let frameDuration = UInt64((duration / Double(frameCount)) * 1_000_000_000)

        for frame in 1...frameCount {
            guard !Task.isCancelled else { return }

            let progress = Float(frame) / Float(frameCount)
            let easedProgress = smoothTouchStep(progress)
            character.scale = startScale + ((endScale - startScale) * easedProgress)

            try? await Task.sleep(nanoseconds: frameDuration)
        }

        guard !Task.isCancelled else { return }
        character.scale = endScale
    }

    private func animateTouchJumpSpin(
        center: SIMD3<Float>,
        baseRootOrientation: simd_quatf,
        jumpHeight: Float,
        duration: TimeInterval
    ) async {
        guard let motionRoot else { return }

        let frameCount = Swift.max(Int(duration * 60), 1)
        let frameDuration = UInt64((duration / Double(frameCount)) * 1_000_000_000)

        for frame in 1...frameCount {
            guard !Task.isCancelled else { return }

            let progress = Float(frame) / Float(frameCount)
            let jumpY = sin(progress * .pi) * jumpHeight
            let spin = simd_quatf(angle: progress * .pi * 2, axis: [0, 1, 0])
            let tilt = simd_quatf(angle: sin(progress * .pi * 2) * 0.18, axis: [0, 0, 1])

            motionRoot.position = center + [0, jumpY, 0]
            motionRoot.orientation = baseRootOrientation * spin * tilt

            try? await Task.sleep(nanoseconds: frameDuration)
        }

        guard !Task.isCancelled else { return }
        motionRoot.position = center
        motionRoot.orientation = baseRootOrientation
    }

    private func startTouchShake() {
        guard let motionRoot else { return }

        stopTouchShake(resetPosition: false)

        let runtime = touchRuntime()
        let center = motionRoot.position
        runtime.centerPosition = center

        let offsetA: SIMD3<Float> = [-0.006, 0.003, 0]
        let offsetB: SIMD3<Float> = [0.006, -0.003, 0]

        var animation = FromToByAnimation<Transform>(
            name: "touchShake",
            from: Transform(
                scale: .init(repeating: 1),
                rotation: motionRoot.transform.rotation,
                translation: center + offsetA
            ),
            to: Transform(
                scale: .init(repeating: 1),
                rotation: motionRoot.transform.rotation,
                translation: center + offsetB
            ),
            duration: 0.06,
            timing: .linear,
            bindTarget: .transform
        )
        animation.repeatMode = .autoReverse

        guard let resource = try? AnimationResource.generate(with: animation) else {
            print("TouchAnimation: shake animation resource 생성 실패")
            return
        }

        runtime.shakeController = motionRoot.playAnimation(resource.repeat())
    }

    private func stopTouchShake(resetPosition: Bool) {
        let runtime = touchRuntime()
        runtime.shakeController?.stop()
        runtime.shakeController = nil

        if resetPosition, let centerPosition = runtime.centerPosition {
            motionRoot?.position = centerPosition
        }

        runtime.centerPosition = nil
    }

    private func applyTouchTint() {
        guard let character else { return }

        let runtime = touchRuntime()
        var didApplyMaterialTint = false

        for modelEntity in touchModelEntities(under: character) {
            guard !isTouchEyeEntity(modelEntity) else { continue }

            let key = ObjectIdentifier(modelEntity)
            guard let originalMaterials = modelEntity.model?.materials else { continue }

            if runtime.originalMaterials[key] == nil {
                runtime.originalMaterials[key] = originalMaterials
            }

            modelEntity.model?.materials = originalMaterials.map { material in
                touchTintedMaterial(from: material)
            }
            didApplyMaterialTint = true
        }

        if !didApplyMaterialTint {
            applyFallbackTouchTint()
        }
    }

    private func touchTintedMaterial(from material: any RealityKit.Material) -> any RealityKit.Material {
        if shouldPreserveTouchMaterial(material) {
            return material
        }

        let tintColor = UIColor(red: 1.0, green: 0.58, blue: 0.54, alpha: 1.0)

        if var simpleMaterial = material as? SimpleMaterial {
            simpleMaterial.color = .init(tint: tintColor)
            return simpleMaterial
        }

        if var physicallyBasedMaterial = material as? PhysicallyBasedMaterial {
            physicallyBasedMaterial.baseColor = .init(tint: tintColor)
            return physicallyBasedMaterial
        }

        if var unlitMaterial = material as? UnlitMaterial {
            unlitMaterial.color = .init(tint: tintColor)
            return unlitMaterial
        }

        return material
    }

    private func isTouchEyeEntity(_ entity: Entity) -> Bool {
        let name = entity.name.lowercased()
        return name.contains("eye")
            || name.contains("pupil")
            || name.contains("iris")
    }

    private func shouldPreserveTouchMaterial(_ material: any RealityKit.Material) -> Bool {
        if let simpleMaterial = material as? SimpleMaterial {
            return isNearlyBlack(simpleMaterial.color.tint)
        }

        if let physicallyBasedMaterial = material as? PhysicallyBasedMaterial {
            return isNearlyBlack(physicallyBasedMaterial.baseColor.tint)
        }

        if let unlitMaterial = material as? UnlitMaterial {
            return isNearlyBlack(unlitMaterial.color.tint)
        }

        return false
    }

    private func isNearlyBlack(_ color: UIColor) -> Bool {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0

        guard color.getRed(
            &red,
            green: &green,
            blue: &blue,
            alpha: &alpha
        ) else {
            return false
        }

        return alpha > 0.5
            && red < 0.08
            && green < 0.08
            && blue < 0.08
    }

    private func applyFallbackTouchTint() {
        guard let motionRoot else { return }

        let runtime = touchRuntime()
        if runtime.tintEntity?.parent != nil { return }

        let tint = ModelEntity(
            mesh: .generateSphere(radius: 0.055),
            materials: [
                SimpleMaterial(
                    color: UIColor(red: 1.0, green: 0.18, blue: 0.12, alpha: 0.18),
                    isMetallic: false
                )
            ]
        )
        tint.name = "OVO_TouchTint"
        tint.position = .zero

        motionRoot.addChild(tint)
        runtime.tintEntity = tint
    }

    private func restoreTouchAppearance() {
        let runtime = touchRuntime()
        runtime.tintEntity?.removeFromParent()
        runtime.tintEntity = nil

        guard let character else {
            runtime.originalMaterials.removeAll()
            return
        }

        for modelEntity in touchModelEntities(under: character) {
            let key = ObjectIdentifier(modelEntity)
            guard let materials = runtime.originalMaterials[key] else { continue }
            modelEntity.model?.materials = materials
        }

        runtime.originalMaterials.removeAll()
    }

    private func safeTouchScale(_ scale: SIMD3<Float>, fallback: SIMD3<Float>) -> SIMD3<Float> {
        guard scale.x.isFinite, scale.y.isFinite, scale.z.isFinite else {
            return fallback
        }

        return scale
    }

    private func smoothTouchStep(_ value: Float) -> Float {
        value * value * (3 - 2 * value)
    }

    private func touchModelEntities(under entity: Entity) -> [ModelEntity] {
        var result: [ModelEntity] = []

        if let modelEntity = entity as? ModelEntity {
            result.append(modelEntity)
        }

        for child in entity.children {
            result.append(contentsOf: touchModelEntities(under: child))
        }

        return result
    }

    private func touchRuntime() -> TouchAnimationRuntime {
        let id = ObjectIdentifier(self)

        if let runtime = touchAnimationRuntimes[id] {
            return runtime
        }

        let runtime = TouchAnimationRuntime()
        touchAnimationRuntimes[id] = runtime
        return runtime
    }
}
