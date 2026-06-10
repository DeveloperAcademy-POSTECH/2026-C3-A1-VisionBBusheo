import Foundation
import RealityKit
import UIKit

extension CharacterController {
    func playAppearConfettiEffect() {
        guard let rootEntity else {
            print("AppearConfettiEffect: rootEntity가 연결되지 않았습니다.")
            return
        }

        let effectRoot = Entity()
        effectRoot.name = "AppearConfettiEffect"
        effectRoot.position = [
            0,
            AnimationConfig.appearConfettiYOffset,
            0
        ]

        addFireworksParticle(to: effectRoot)
        addVisibleConfettiPieces(to: effectRoot)
        rootEntity.addChild(effectRoot)

        Task { @MainActor in
            let lifetime = AnimationConfig.appearConfettiCleanupDelay
            try? await Task.sleep(nanoseconds: UInt64(lifetime * 1_000_000_000))
            effectRoot.removeFromParent()
        }
    }

    private func addFireworksParticle(to effectRoot: Entity) {
        let particleEntity = Entity()
        particleEntity.name = "AppearConfettiParticle"

        var confetti = ParticleEmitterComponent.Presets.fireworks
        confetti.timing = .once(
            emit: .init(duration: AnimationConfig.appearConfettiEmitDuration)
        )
        confetti.emitterShape = .sphere
        confetti.birthLocation = .volume
        confetti.birthDirection = .world
        confetti.emitterShapeSize = [
            AnimationConfig.appearConfettiEmitterRadius,
            AnimationConfig.appearConfettiEmitterRadius,
            AnimationConfig.appearConfettiEmitterRadius
        ]
        confetti.speed = AnimationConfig.appearConfettiSpeed
        confetti.speedVariation = AnimationConfig.appearConfettiSpeedVariation
        confetti.burstCount = AnimationConfig.appearConfettiBurstCount
        confetti.mainEmitter.lifeSpan = AnimationConfig.appearConfettiLifeSpan
        confetti.mainEmitter.lifeSpanVariation = AnimationConfig.appearConfettiLifeSpanVariation
        confetti.mainEmitter.size = AnimationConfig.appearConfettiParticleSize
        confetti.mainEmitter.sizeVariation = AnimationConfig.appearConfettiParticleSizeVariation
        confetti.mainEmitter.acceleration = [0, AnimationConfig.appearConfettiGravity, 0]
        confetti.mainEmitter.angleVariation = Float.pi
        confetti.mainEmitter.angularSpeedVariation = AnimationConfig.appearConfettiAngularSpeedVariation
        confetti.mainEmitter.color = .evolving(
            start: .random(a: .ovoPastelPink, b: .ovoPastelLemon),
            end: .random(a: .ovoPastelMint, b: .ovoPastelSky)
        )
        confetti.restart()

        particleEntity.components.set(confetti)
        effectRoot.addChild(particleEntity)
    }

    private func addVisibleConfettiPieces(to effectRoot: Entity) {
        let colors: [UIColor] = [
            .ovoPastelPink,
            .ovoPastelLemon,
            .ovoPastelMint,
            .ovoPastelSky,
            .ovoPastelPeach,
            .ovoPastelLavender
        ]

        for index in 0..<AnimationConfig.appearConfettiPieceCount {
            let color = colors[index % colors.count]
            let piece = ModelEntity(
                mesh: .generateBox(
                    width: AnimationConfig.appearConfettiPieceWidth,
                    height: AnimationConfig.appearConfettiPieceHeight,
                    depth: AnimationConfig.appearConfettiPieceDepth
                ),
                materials: [
                    SimpleMaterial(color: color, isMetallic: false)
                ]
            )

            piece.name = "AppearConfettiPiece"
            piece.position = .zero
            piece.orientation = randomConfettiRotation()
            piece.components.set(OpacityComponent(opacity: 1))
            effectRoot.addChild(piece)

            animateConfettiPiece(piece, index: index)
        }
    }

    private func animateConfettiPiece(
        _ piece: ModelEntity,
        index: Int
    ) {
        let angle = (Float(index) / Float(AnimationConfig.appearConfettiPieceCount))
            * 2
            * Float.pi
        let radius = Float.random(in: 0.06...AnimationConfig.appearConfettiPieceSpreadRadius)
        let horizontalOffset = SIMD3<Float>(
            cos(angle) * radius,
            0,
            sin(angle) * radius
        )
        let endPosition = horizontalOffset - [
            0,
            AnimationConfig.appearConfettiPieceFallHeight,
            0
        ]
        let peakHeight = AnimationConfig.appearConfettiPieceLiftHeight
            + Float.random(in: -0.03...0.03)
        let startRotation = piece.orientation
        let endRotation = randomConfettiRotation()

        Task { @MainActor in
            let duration = AnimationConfig.appearConfettiPieceDuration
            let frameCount = Swift.max(Int(duration * 60), 1)
            let frameDuration = UInt64((duration / Double(frameCount)) * 1_000_000_000)

            for frame in 1...frameCount {
                let progress = Float(frame) / Float(frameCount)
                if progress >= AnimationConfig.appearConfettiPieceRemovalProgress {
                    piece.removeFromParent()
                    return
                }

                let horizontalProgress = easeOutCubic(progress)
                let arcHeight = confettiVerticalOffset(
                    progress,
                    peakHeight: peakHeight
                )

                piece.position = (endPosition * horizontalProgress) + [0, arcHeight, 0]
                piece.orientation = simd_slerp(startRotation, endRotation, progress)
                piece.components.set(OpacityComponent(opacity: confettiAlpha(progress)))

                try? await Task.sleep(nanoseconds: frameDuration)
            }

            piece.removeFromParent()
        }
    }

    private func randomConfettiRotation() -> simd_quatf {
        let rawAxis = SIMD3<Float>(
            Float.random(in: -1...1),
            Float.random(in: -1...1),
            Float.random(in: -1...1)
        )
        let axis = simd_length(rawAxis) > 0.001
            ? simd_normalize(rawAxis)
            : SIMD3<Float>(0, 1, 0)

        return simd_quatf(
            angle: Float.random(in: 0...(2 * Float.pi)),
            axis: axis
        )
    }

    private func smoothConfettiStep(_ value: Float) -> Float {
        let clampedValue = min(max(value, 0), 1)
        return clampedValue * clampedValue * (3 - (2 * clampedValue))
    }

    private func easeOutCubic(_ value: Float) -> Float {
        let clampedValue = min(max(value, 0), 1)
        return 1 - pow(1 - clampedValue, 3)
    }

    private func confettiVerticalOffset(
        _ progress: Float,
        peakHeight: Float
    ) -> Float {
        let popProgress = AnimationConfig.appearConfettiPiecePopProgress

        if progress < popProgress {
            let popPhase = progress / popProgress
            return peakHeight * easeOutCubic(popPhase)
        }

        let fallPhase = (progress - popProgress) / (1 - popProgress)
        let fallProgress = smoothConfettiStep(fallPhase)
        return peakHeight - (
            (peakHeight + AnimationConfig.appearConfettiPieceFallHeight)
                * fallProgress
        )
    }

    private func confettiAlpha(_ progress: Float) -> Float {
        let fadeStart = AnimationConfig.appearConfettiPieceFadeStartProgress
        guard progress > fadeStart else {
            return 1
        }

        let fadeEnd = AnimationConfig.appearConfettiPieceRemovalProgress
        let fadeProgress = min((progress - fadeStart) / (fadeEnd - fadeStart), 1)
        return 1 - ((1 - AnimationConfig.appearConfettiPieceEndAlpha) * fadeProgress)
    }
}

private extension UIColor {
    static let ovoPastelPink = UIColor(red: 1.00, green: 0.72, blue: 0.80, alpha: 1)
    static let ovoPastelLemon = UIColor(red: 1.00, green: 0.91, blue: 0.55, alpha: 1)
    static let ovoPastelMint = UIColor(red: 0.67, green: 0.92, blue: 0.78, alpha: 1)
    static let ovoPastelSky = UIColor(red: 0.63, green: 0.82, blue: 1.00, alpha: 1)
    static let ovoPastelPeach = UIColor(red: 1.00, green: 0.73, blue: 0.60, alpha: 1)
    static let ovoPastelLavender = UIColor(red: 0.78, green: 0.72, blue: 1.00, alpha: 1)
}
