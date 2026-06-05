import Foundation
import RealityKit
import simd

extension CharacterController {
    func playStationaryAction(_ action: StationaryAction) {
        switch action {
        case .spin(let direction):
            playStationarySpin(direction: direction)
        case .jump(let height):
            playStationaryJump(height: height)
        case .flip(let direction):
            playStationaryFlip(direction: direction)
        case .headSpin(let direction):
            playStationaryHeadSpin(direction: direction)
        case .combo(let direction, let jumpHeight):
            playStationaryCombo(direction: direction, jumpHeight: jumpHeight)
        case .angry, .pulse, .jumpSpin:
            print("[StationaryAction]: \(action.name)은 다음 단계에서 기존 touch 모션을 이식할 예정입니다.")
        }
    }

    func interruptStationaryAction() {
        stationaryActionTask?.cancel()
        stationaryActionTask = nil
    }

    func runStationaryAction(
        _ action: StationaryAction,
        animation: @escaping (StationaryActionPose) async -> Void
    ) {
        guard stationaryActionTask == nil else {
            print("[StationaryAction]: \(action.name) 요청 무시 - 이미 1회성 액션 재생 중")
            return
        }

        guard let character, let motionRoot, let bobbingPivot else {
            print("[StationaryAction]: \(action.name) 재생 실패 - 엔티티가 연결되지 않았습니다.")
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
            print("[StationaryAction]: \(action.name) 시작")
            self.playStationaryActionSound(from: action.soundNames, label: action.name)
            await animation(pose)

            guard !Task.isCancelled else {
                return
            }

            self.restoreStationaryActionPose(pose)
            self.stationaryActionTask = nil
            self.transition(to: .idle, force: true)
            print("[StationaryAction]: \(action.name) 완료")
        }
    }

    func restoreStationaryActionPose(_ pose: StationaryActionPose) {
        motionRoot?.transform = pose.motionRootTransform
        bobbingPivot?.transform = pose.bobbingPivotTransform
        character?.transform = pose.characterTransform
    }

    func animateStationaryAction(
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

    func stationaryJumpOffset(progress: Float, height: Float) -> Float {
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

struct StationaryActionPose {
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
