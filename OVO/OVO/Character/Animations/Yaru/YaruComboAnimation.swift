import Foundation
import RealityKit
import simd

extension CharacterController {
    func playYaruCombo(
        direction: YaruTurnDirection = .clockwise,
        jumpHeight: Float? = nil
    ) {
        let actionJumpHeight = jumpHeight ?? AnimationConfig.yaruComboJumpHeight

        runYaruAction(
            .combo(direction: direction, jumpHeight: jumpHeight)
        ) { pose in
            await self.animateYaruAction(
                duration: AnimationConfig.yaruComboDuration
            ) { progress in
                let yaw = simd_quatf(
                    angle: direction.yawSign * 2 * .pi * progress,
                    axis: [0, 1, 0]
                )
                self.motionRoot?.orientation = pose.motionRootOrientation * yaw
                self.bobbingPivot?.position = pose.bobbingPivotPosition
                    + [0, self.yaruJumpOffset(progress: progress, height: actionJumpHeight), 0]
            }
        }
    }
}
