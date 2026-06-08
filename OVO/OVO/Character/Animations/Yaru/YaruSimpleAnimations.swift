import Foundation
import RealityKit
import simd

extension CharacterController {
    func playYaruSpin(direction: YaruTurnDirection) {
        runYaruAction(
            .spin(direction: direction)
        ) { pose in
            await self.animateYaruAction(
                duration: AnimationConfig.yaruSpinDuration
            ) { progress in
                let yaw = simd_quatf(
                    angle: direction.yawSign * 2 * .pi * progress,
                    axis: [0, 1, 0]
                )
                self.yaruRoot?.orientation = pose.yaruRootOrientation * yaw
            }
        }
    }

    func playYaruJump(height: Float) {
        runYaruAction(
            .jump(height: height)
        ) { pose in
            await self.animateYaruAction(
                duration: AnimationConfig.yaruJumpDuration
            ) { progress in
                self.yaruRoot?.position = pose.yaruRootPosition
                    + [0, self.yaruLightJumpOffset(progress: progress, height: height), 0]
            }
        }
    }
}
