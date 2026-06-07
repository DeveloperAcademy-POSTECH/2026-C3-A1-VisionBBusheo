import Foundation
import RealityKit
import simd

extension CharacterController {
    func playRandomPassiveYaruAction() {
        playYaruAction(.randomPassiveAction(), isUserInteraction: false)
    }

    func playYaruTilt() {
        runYaruAction(.tilt) { pose in
            await self.animateYaruAction(
                duration: AnimationConfig.yaruTiltDuration
            ) { progress in
                let roll = simd_quatf(
                    angle: sin(progress * 2 * .pi) * AnimationConfig.yaruTiltAngle,
                    axis: [0, 0, 1]
                )
                self.yaruRoot?.orientation = pose.yaruRootOrientation * roll
            }
        }
    }

    func playYaruSmallHop() {
        runYaruAction(.smallHop) { pose in
            await self.animateYaruAction(
                duration: AnimationConfig.yaruSmallHopDuration
            ) { progress in
                self.yaruRoot?.position = pose.yaruRootPosition
                    + [
                        0,
                        self.yaruJumpOffset(
                            progress: progress,
                            height: AnimationConfig.yaruSmallHopHeight
                        ),
                        0
                    ]
            }
        }
    }

    func playYaruWiggle() {
        runYaruAction(.wiggle) { pose in
            await self.animateYaruAction(
                duration: AnimationConfig.yaruWiggleDuration
            ) { progress in
                let yaw = simd_quatf(
                    angle: sin(progress * 4 * .pi) * AnimationConfig.yaruWiggleAngle,
                    axis: [0, 1, 0]
                )
                self.yaruRoot?.orientation = pose.yaruRootOrientation * yaw
            }
        }
    }

    func playYaruPeek() {
        runYaruAction(.peek) { pose in
            await self.animateYaruAction(
                duration: AnimationConfig.yaruPeekDuration
            ) { progress in
                let peekProgress = sin(progress * .pi)
                let peekOffset = -peekProgress * AnimationConfig.yaruPeekDistance
                let yaw = simd_quatf(
                    angle: peekProgress * AnimationConfig.yaruPeekYawAngle,
                    axis: [0, 1, 0]
                )
                let roll = simd_quatf(
                    angle: -peekProgress * AnimationConfig.yaruPeekRollAngle,
                    axis: [0, 0, 1]
                )

                self.yaruRoot?.position = pose.yaruRootPosition + [0, 0, peekOffset]
                self.yaruRoot?.orientation = pose.yaruRootOrientation * yaw * roll
            }
        }
    }
}
