import Foundation
import RealityKit
import simd

extension CharacterController {
    func playStationaryHeadSpin(direction: StationaryTurnDirection) {
        runStationaryAction(
            .headSpin(direction: direction)
        ) { pose in
            let frontPitch = simd_quatf(angle: -.pi, axis: [1, 0, 0])

            await self.animateStationaryAction(
                duration: AnimationConfig.stationaryHeadSpinPitchDuration
            ) { progress in
                let pitch = simd_slerp(
                    simd_quatf(angle: 0, axis: [1, 0, 0]),
                    frontPitch,
                    progress
                )
                self.motionRoot?.orientation = pose.motionRootOrientation * pitch
            }

            guard !Task.isCancelled else { return }

            await self.animateStationaryAction(
                duration: AnimationConfig.stationaryHeadSpinYawDuration
            ) { progress in
                let yaw = simd_quatf(
                    angle: direction.yawSign * 10 * .pi * progress,
                    axis: [0, 1, 0]
                )
                self.motionRoot?.orientation = pose.motionRootOrientation * yaw * frontPitch
            }

            guard !Task.isCancelled else { return }

            await self.animateStationaryAction(
                duration: AnimationConfig.stationaryHeadSpinPitchDuration
            ) { progress in
                let pitch = simd_slerp(
                    frontPitch,
                    simd_quatf(angle: 0, axis: [1, 0, 0]),
                    progress
                )
                self.motionRoot?.orientation = pose.motionRootOrientation * pitch
                self.bobbingPivot?.position = pose.bobbingPivotPosition
                    + [
                        0,
                        self.stationaryJumpOffset(
                            progress: progress,
                            height: AnimationConfig.stationaryHeadSpinJumpHeight
                        ),
                        0
                    ]
            }
        }
    }
}
