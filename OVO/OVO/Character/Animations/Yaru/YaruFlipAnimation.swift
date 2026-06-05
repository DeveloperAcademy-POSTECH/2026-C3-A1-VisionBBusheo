import Foundation
import RealityKit
import simd

extension CharacterController {
    func playYaruFlip(direction: YaruFlipDirection) {
        runYaruAction(
            .flip(direction: direction)
        ) { pose in
            await self.animateYaruAction(
                duration: AnimationConfig.yaruFlipDuration
            ) { progress in
                let pitch = simd_quatf(
                    angle: direction.pitchSign * 2 * .pi * progress,
                    axis: [1, 0, 0]
                )
                self.yaruRoot?.orientation = pose.yaruRootOrientation * pitch
                self.yaruRoot?.position = pose.yaruRootPosition
                    + [
                        0,
                        self.yaruJumpOffset(
                            progress: progress,
                            height: AnimationConfig.yaruFlipRiseHeight
                        ),
                        0
                    ]
            }
        }
    }
}
