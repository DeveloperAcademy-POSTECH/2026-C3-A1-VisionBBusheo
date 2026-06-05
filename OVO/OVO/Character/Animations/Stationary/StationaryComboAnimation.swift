import Foundation
import RealityKit
import simd

extension CharacterController {
    func playStationaryCombo(
        direction: StationaryTurnDirection = .clockwise,
        jumpHeight: Float? = nil
    ) {
        let actionJumpHeight = jumpHeight ?? AnimationConfig.stationaryComboJumpHeight

        runStationaryAction(
            .combo(direction: direction, jumpHeight: jumpHeight)
        ) { pose in
            await self.animateStationaryAction(
                duration: AnimationConfig.stationaryComboDuration
            ) { progress in
                let yaw = simd_quatf(
                    angle: direction.yawSign * 2 * .pi * progress,
                    axis: [0, 1, 0]
                )
                self.motionRoot?.orientation = pose.motionRootOrientation * yaw
                self.bobbingPivot?.position = pose.bobbingPivotPosition
                    + [0, self.stationaryJumpOffset(progress: progress, height: actionJumpHeight), 0]
            }
        }
    }
}
