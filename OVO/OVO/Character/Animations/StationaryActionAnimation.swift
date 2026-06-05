import Foundation
import RealityKit
import simd

enum StationaryTurnDirection {
    case clockwise
    case counterClockwise

    init?(rawValue: Int) {
        switch rawValue {
        case 0:
            self = .clockwise
        case 1:
            self = .counterClockwise
        default:
            return nil
        }
    }

    var yawSign: Float {
        switch self {
        case .clockwise:
            -1
        case .counterClockwise:
            1
        }
    }
}

enum StationaryFlipDirection {
    case back
    case front

    init?(rawValue: Int) {
        switch rawValue {
        case 0:
            self = .back
        case 1:
            self = .front
        default:
            return nil
        }
    }

    var pitchSign: Float {
        switch self {
        case .back:
            1
        case .front:
            -1
        }
    }
}

extension CharacterController {
    func playStationarySpin(direction: StationaryTurnDirection) {
        runStationaryAction(
            name: "spin",
            soundNames: AnimationConfig.stationarySpinSoundNames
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
            name: "jump",
            soundNames: AnimationConfig.stationaryJumpSoundNames
        ) { pose in
            await self.animateStationaryAction(
                duration: AnimationConfig.stationaryJumpDuration
            ) { progress in
                self.bobbingPivot?.position = pose.bobbingPivotPosition
                    + [0, self.stationaryJumpOffset(progress: progress, height: height), 0]
            }
        }
    }

    func playStationaryFlip(direction: StationaryFlipDirection) {
        runStationaryAction(
            name: "flip",
            soundNames: AnimationConfig.stationaryFlipSoundNames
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

    func playStationaryHeadSpin(direction: StationaryTurnDirection) {
        runStationaryAction(
            name: "headSpin",
            soundNames: AnimationConfig.stationaryHeadSpinSoundNames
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

    func playStationaryCombo(
        direction: StationaryTurnDirection = .clockwise,
        jumpHeight: Float? = nil
    ) {
        let actionJumpHeight = jumpHeight ?? AnimationConfig.stationaryComboJumpHeight

        runStationaryAction(
            name: "combo",
            soundNames: AnimationConfig.stationaryComboSoundNames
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

    func interruptStationaryAction() {
        stationaryActionTask?.cancel()
        stationaryActionTask = nil
    }

    private func runStationaryAction(
        name: String,
        soundNames: [String],
        animation: @escaping (StationaryActionPose) async -> Void
    ) {
        guard stationaryActionTask == nil else {
            print("[StationaryAction]: \(name) 요청 무시 - 이미 1회성 액션 재생 중")
            return
        }

        guard let character, let motionRoot, let bobbingPivot else {
            print("[StationaryAction]: \(name) 재생 실패 - 엔티티가 연결되지 않았습니다.")
            return
        }

        interruptAppear()
        interruptGlide()
        stopTouchAnimationImmediately()
        stopBobbingForInterrupt()
        character.components.remove(BillboardComponent.self)

        let pose = StationaryActionPose(
            motionRootTransform: motionRoot.transform,
            bobbingPivotTransform: bobbingPivot.transform,
            characterTransform: character.transform
        )

        stationaryActionTask = Task { @MainActor in
            print("[StationaryAction]: \(name) 시작")
            self.playStationaryActionSound(from: soundNames, label: name)
            await animation(pose)

            guard !Task.isCancelled else {
                return
            }

            self.restoreStationaryActionPose(pose)
            self.stationaryActionTask = nil
            self.transition(to: .idle, force: true)
            print("[StationaryAction]: \(name) 완료")
        }
    }

    private func restoreStationaryActionPose(_ pose: StationaryActionPose) {
        motionRoot?.transform = pose.motionRootTransform
        bobbingPivot?.transform = pose.bobbingPivotTransform
        character?.transform = pose.characterTransform
    }

    private func animateStationaryAction(
        duration: TimeInterval,
        update: @escaping (Float) -> Void
    ) async {
        let frameDuration: UInt64 = 16_666_667
        let startTime = Date()

        while !Task.isCancelled {
            let elapsed = Date().timeIntervalSince(startTime)
            let progress = stationaryEasedProgress(
                stationaryProgress(elapsed: elapsed, duration: duration)
            )

            update(Float(progress))

            guard progress < 1 else {
                break
            }

            do {
                try await Task.sleep(nanoseconds: frameDuration)
            } catch {
                return
            }
        }
    }

    private func stationaryJumpOffset(progress: Float, height: Float) -> Float {
        sin(progress * .pi) * height
    }

    private func stationaryProgress(elapsed: TimeInterval, duration: TimeInterval) -> Double {
        guard duration > 0 else {
            return 1
        }

        return min(max(elapsed / duration, 0), 1)
    }

    private func stationaryEasedProgress(_ value: Double) -> Double {
        value * value * (3 - (2 * value))
    }
}

private struct StationaryActionPose {
    let motionRootTransform: Transform
    let bobbingPivotTransform: Transform
    let characterTransform: Transform

    var motionRootOrientation: simd_quatf {
        motionRootTransform.rotation
    }

    var bobbingPivotPosition: SIMD3<Float> {
        bobbingPivotTransform.translation
    }
}
