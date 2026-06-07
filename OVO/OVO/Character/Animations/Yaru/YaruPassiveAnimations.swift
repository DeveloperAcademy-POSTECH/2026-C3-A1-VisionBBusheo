import Foundation
import RealityKit
import simd

extension CharacterController {
    func playRandomPassiveYaruAction() {
        playYaruAction(.randomPassiveAction())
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
                let peekOffset = -sin(progress * .pi) * AnimationConfig.yaruPeekDistance
                self.yaruRoot?.position = pose.yaruRootPosition + [0, 0, peekOffset]
            }
        }
    }
}
