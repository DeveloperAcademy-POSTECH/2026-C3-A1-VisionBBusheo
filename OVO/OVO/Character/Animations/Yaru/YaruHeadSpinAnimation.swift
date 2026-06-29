import Foundation
import RealityKit
import simd

extension CharacterController {
    func playYaruHeadSpin(direction: YaruTurnDirection) {
        runYaruAction(
            .headSpin(direction: direction)
        ) { pose in
            let frontPitch = simd_quatf(angle: -.pi, axis: [1, 0, 0])
            let baseEyesTransform = pose.eyesTransform

            await self.animateYaruAction(
                duration: AnimationConfig.yaruHeadSpinPitchDuration
            ) { progress in
                let pitch = simd_slerp(
                    simd_quatf(angle: 0, axis: [1, 0, 0]),
                    frontPitch,
                    progress
                )
                self.yaruRoot?.orientation = pose.yaruRootOrientation * pitch
                self.applyYaruEyesScale(
                    from: baseEyesTransform,
                    toScale: AnimationConfig.yaruEyesClosedScale,
                    progress: progress
                )
            }

            guard !Task.isCancelled else { return }

            await self.animateYaruAction(
                duration: AnimationConfig.yaruHeadSpinYawDuration
            ) { progress in
                let yaw = simd_quatf(
                    angle: direction.yawSign
                        * 2
                        * .pi
                        * AnimationConfig.yaruHeadSpinTurnCount
                        * progress,
                    axis: [0, 1, 0]
                )
                self.yaruRoot?.orientation = pose.yaruRootOrientation * yaw * frontPitch
                self.applyYaruEyesScale(
                    from: baseEyesTransform,
                    toScale: AnimationConfig.yaruEyesClosedScale,
                    progress: 1
                )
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
                self.yaruRoot?.orientation = pose.yaruRootOrientation * pitch
                self.yaruRoot?.position = pose.yaruRootPosition
                    + [
                        0,
                        self.yaruJumpOffset(
                            progress: progress,
                            height: AnimationConfig.yaruHeadSpinJumpHeight
                        ),
                        0
                    ]
                self.applyYaruEyesScale(
                    from: baseEyesTransform,
                    fromScale: AnimationConfig.yaruEyesClosedScale,
                    toScale: SIMD3<Float>(1, 1, 1),
                    progress: progress
                )
            }
        }
    }
}
