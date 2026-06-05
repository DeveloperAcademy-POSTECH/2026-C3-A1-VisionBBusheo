import Foundation
import RealityKit
import simd

extension CharacterController {
    func playStationarySpin(direction: StationaryTurnDirection) {
        runStationaryAction(
            .spin(direction: direction)
        ) { pose in
            await self.animateStationaryAction(
                duration: AnimationConfig.stationarySpinDuration
            ) { progress in
                let yaw = simd_quatf(
                    angle: direction.yawSign * 2 * .pi * progress,
                    axis: [0, 1, 0]
                )
                self.motionRoot?.orientation = pose.motionRootOrientation * yaw
            }
        }
    }

    func playStationaryJump(height: Float) {
        runStationaryAction(
            .jump(height: height)
        ) { pose in
            await self.animateStationaryAction(
                duration: AnimationConfig.stationaryJumpDuration
            ) { progress in
                self.bobbingPivot?.position = pose.bobbingPivotPosition
                    + [0, self.stationaryJumpOffset(progress: progress, height: height), 0]
            }
        }
    }
}
