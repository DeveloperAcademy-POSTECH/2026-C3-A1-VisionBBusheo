import Foundation
import RealityKit
import simd

extension CharacterController {
    func playYaruHeadSpin(direction: YaruTurnDirection) {
        runYaruAction(
            .headSpin(direction: direction)
        ) { pose in
            let frontPitch = simd_quatf(angle: -.pi, axis: [1, 0, 0])

            await self.animateYaruAction(
                duration: AnimationConfig.yaruHeadSpinPitchDuration
            ) { progress in
                let pitch = simd_slerp(
                    simd_quatf(angle: 0, axis: [1, 0, 0]),
                    frontPitch,
                    progress
                )
                self.motionRoot?.orientation = pose.motionRootOrientation * pitch
            }

            guard !Task.isCancelled else { return }

            await self.animateYaruAction(
                duration: AnimationConfig.yaruHeadSpinYawDuration
            ) { progress in
                let yaw = simd_quatf(
                    angle: direction.yawSign * 10 * .pi * progress,
                    axis: [0, 1, 0]
                )
                self.motionRoot?.orientation = pose.motionRootOrientation * yaw * frontPitch
            }

            guard !Task.isCancelled else { return }

            await self.animateYaruAction(
                duration: AnimationConfig.yaruHeadSpinPitchDuration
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
                        self.yaruJumpOffset(
                            progress: progress,
                            height: AnimationConfig.yaruHeadSpinJumpHeight
                        ),
                        0
                    ]
            }
        }
    }
}
