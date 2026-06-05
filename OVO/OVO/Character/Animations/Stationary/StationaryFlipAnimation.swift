import Foundation
import RealityKit
import simd

extension CharacterController {
    func playStationaryFlip(direction: StationaryFlipDirection) {
        runStationaryAction(
            .flip(direction: direction)
        ) { pose in
            await self.animateStationaryAction(
                duration: AnimationConfig.stationaryFlipDuration
            ) { progress in
                let pitch = simd_quatf(
                    angle: direction.pitchSign * 2 * .pi * progress,
                    axis: [1, 0, 0]
                )
                self.motionRoot?.orientation = pose.motionRootOrientation * pitch
                self.bobbingPivot?.position = pose.bobbingPivotPosition
                    + [
                        0,
                        self.stationaryJumpOffset(
                            progress: progress,
                            height: AnimationConfig.stationaryFlipRiseHeight
                        ),
                        0
                    ]
            }
        }
    }
}
