import Foundation
import RealityKit
import UIKit
import simd

@MainActor
private final class YaruTouchAppearanceRuntime {
    var tintEntity: ModelEntity?
    var originalMaterials: [ObjectIdentifier: [any RealityKit.Material]] = [:]
}

@MainActor
private var yaruTouchAppearanceRuntimes: [ObjectIdentifier: YaruTouchAppearanceRuntime] = [:]

extension CharacterController {
    func playYaruAngry() {
        runYaruAction(.angry) { pose in
            guard let character = self.character else { return }

            self.applyYaruAngryAppearance()
            let baseScale = character.scale
            let baseEyesTransform = pose.eyesTransform

            await self.animateYaruAction(duration: 0.14) { progress in
                character.scale = baseScale + (((baseScale * 1.2) - baseScale) * progress)
                self.applyYaruEyesScale(
                    from: baseEyesTransform,
                    toScale: AnimationConfig.yaruEyesClosedScale,
                    progress: progress
                )
            }

            guard !Task.isCancelled else { return }

            await self.animateYaruShake(
                center: pose.yaruRootPosition,
                baseOrientation: pose.yaruRootOrientation,
                duration: 0.78,
                eyesTransform: baseEyesTransform
            )

            guard !Task.isCancelled else { return }

            await self.animateYaruAction(duration: 0.16) { progress in
                character.scale = (baseScale * 1.2) + ((pose.characterTransform.scale - (baseScale * 1.2)) * progress)
                self.applyYaruEyesScale(
                    from: baseEyesTransform,
                    fromScale: AnimationConfig.yaruEyesClosedScale,
                    toScale: SIMD3<Float>(1, 1, 1),
                    progress: progress
                )
            }

            self.restoreYaruAngryAppearance()
        }
    }

    func playYaruPulse() {
        runYaruAction(.pulse) { pose in
            guard let character = self.character else { return }

            let baseScale = character.scale
            await self.animateYaruScale(
                from: baseScale,
                to: baseScale * 1.2,
                duration: 0.22
            )

            guard !Task.isCancelled else { return }

            await self.animateYaruScale(
                from: character.scale,
                to: pose.characterTransform.scale,
                duration: 0.24
            )
        }
    }

    func playYaruJumpSpin() {
        runYaruAction(.jumpSpin) { pose in
            guard let character = self.character else { return }

            let baseScale = character.scale
            await self.animateYaruScale(
                from: baseScale,
                to: baseScale * 1.2,
                duration: 0.1
            )

            guard !Task.isCancelled else { return }

            await self.animateYaruJumpSpin(
                center: pose.yaruRootPosition,
                baseRootOrientation: pose.yaruRootOrientation,
                jumpHeight: 0.08,
                duration: 0.72
            )

            guard !Task.isCancelled else { return }

            await self.animateYaruScale(
                from: character.scale,
                to: pose.characterTransform.scale,
                duration: 0.1
            )
        }
    }

    func restoreYaruAngryAppearance() {
        let runtime = yaruTouchAppearanceRuntime()
        runtime.tintEntity?.removeFromParent()
        runtime.tintEntity = nil

        guard let character else {
            runtime.originalMaterials.removeAll()
            return
        }

        for modelEntity in yaruModelEntities(under: character) {
            let key = ObjectIdentifier(modelEntity)
            guard let materials = runtime.originalMaterials[key] else { continue }
            modelEntity.model?.materials = materials
        }

        runtime.originalMaterials.removeAll()
    }

    private func animateYaruScale(
        from startScale: SIMD3<Float>,
        to endScale: SIMD3<Float>,
        duration: TimeInterval
    ) async {
        guard let character else { return }

        await animateYaruAction(duration: duration) { progress in
            character.scale = startScale + ((endScale - startScale) * progress)
        }
    }

    private func animateYaruShake(
        center: SIMD3<Float>,
        baseOrientation: simd_quatf,
        duration: TimeInterval,
        eyesTransform: Transform?
    ) async {
        await animateYaruAction(duration: duration) { progress in
            let phase = sin(progress * .pi * 8)
            let offset: SIMD3<Float> = [
                phase * 0.004,
                cos(progress * .pi * 8) * 0.002,
                0
            ]
            self.yaruRoot?.position = center + offset
            self.yaruRoot?.orientation = baseOrientation
            self.applyYaruEyesScale(
                from: eyesTransform,
                toScale: AnimationConfig.yaruEyesClosedScale,
                progress: 1
            )
        }
    }

    private func animateYaruJumpSpin(
        center: SIMD3<Float>,
        baseRootOrientation: simd_quatf,
        jumpHeight: Float,
        duration: TimeInterval
    ) async {
        await animateYaruAction(duration: duration) { progress in
            let jumpY = sin(progress * .pi) * jumpHeight
            let spin = simd_quatf(angle: progress * .pi * 2, axis: [0, 1, 0])
            let tilt = simd_quatf(angle: sin(progress * .pi * 2) * 0.18, axis: [0, 0, 1])

            self.yaruRoot?.position = center + [0, jumpY, 0]
            self.yaruRoot?.orientation = baseRootOrientation * spin * tilt
        }
    }

    private func applyYaruAngryAppearance() {
        guard let character else { return }

        let runtime = yaruTouchAppearanceRuntime()
        var didApplyMaterialTint = false

        for modelEntity in yaruModelEntities(under: character) {
            guard !isYaruEyeEntity(modelEntity) else { continue }

            let key = ObjectIdentifier(modelEntity)
            guard let originalMaterials = modelEntity.model?.materials else { continue }

            if runtime.originalMaterials[key] == nil {
                runtime.originalMaterials[key] = originalMaterials
            }

            modelEntity.model?.materials = originalMaterials.map { material in
                yaruTintedMaterial(from: material)
            }
            didApplyMaterialTint = true
        }

        if !didApplyMaterialTint {
            applyFallbackYaruAngryTint()
        }
    }

    private func yaruTintedMaterial(from material: any RealityKit.Material) -> any RealityKit.Material {
        if shouldPreserveYaruMaterial(material) {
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

    private func isYaruEyeEntity(_ entity: Entity) -> Bool {
        let name = entity.name.lowercased()
        return name.contains("eye")
            || name.contains("pupil")
            || name.contains("iris")
    }

    func applyYaruEyesScale(
        from baseTransform: Transform?,
        fromScale startScale: SIMD3<Float> = SIMD3<Float>(1, 1, 1),
        toScale endScale: SIMD3<Float>,
        progress: Float
    ) {
        guard let eyesEntity, let baseTransform else { return }

        var nextEyes = baseTransform
        let blendedScale = startScale + ((endScale - startScale) * progress)
        nextEyes.scale = baseTransform.scale * blendedScale
        eyesEntity.transform = nextEyes
    }

    private func shouldPreserveYaruMaterial(_ material: any RealityKit.Material) -> Bool {
        if let simpleMaterial = material as? SimpleMaterial {
            return isNearlyBlackYaruMaterial(simpleMaterial.color.tint)
        }

        if let physicallyBasedMaterial = material as? PhysicallyBasedMaterial {
            return isNearlyBlackYaruMaterial(physicallyBasedMaterial.baseColor.tint)
        }

        if let unlitMaterial = material as? UnlitMaterial {
            return isNearlyBlackYaruMaterial(unlitMaterial.color.tint)
        }

        return false
    }

    private func isNearlyBlackYaruMaterial(_ color: UIColor) -> Bool {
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

    private func applyFallbackYaruAngryTint() {
        guard let yaruRoot else { return }

        let runtime = yaruTouchAppearanceRuntime()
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
        tint.name = "OVO_YaruAngryTint"
        tint.position = .zero

        yaruRoot.addChild(tint)
        runtime.tintEntity = tint
    }

    private func yaruModelEntities(under entity: Entity) -> [ModelEntity] {
        var result: [ModelEntity] = []

        if let modelEntity = entity as? ModelEntity {
            result.append(modelEntity)
        }

        for child in entity.children {
            result.append(contentsOf: yaruModelEntities(under: child))
        }

        return result
    }

    private func yaruTouchAppearanceRuntime() -> YaruTouchAppearanceRuntime {
        let id = ObjectIdentifier(self)

        if let runtime = yaruTouchAppearanceRuntimes[id] {
            return runtime
        }

        let runtime = YaruTouchAppearanceRuntime()
        yaruTouchAppearanceRuntimes[id] = runtime
        return runtime
    }
}
