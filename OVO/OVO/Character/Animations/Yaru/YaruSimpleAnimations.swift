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
                self.motionRoot?.orientation = pose.motionRootOrientation * yaw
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
                self.bobbingPivot?.position = pose.bobbingPivotPosition
                    + [0, self.yaruJumpOffset(progress: progress, height: height), 0]
            }
        }
    }
}
