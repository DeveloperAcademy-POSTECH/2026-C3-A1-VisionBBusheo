import Foundation
import RealityKit
import simd

enum YaruPendingCommand {
    case action(YaruAction, isUserInteraction: Bool)
    case glide(
        to: SIMD3<Float>,
        keepsPassiveActionAllowed: Bool,
        forceStartSound: Bool?
    )
    case resetPosition
}

extension CharacterController {
    func playYaruAction(_ action: YaruAction, isUserInteraction: Bool = true) {
        guard !isPetReleasePlaying else {
            print("[YaruAction]: 쓰다듬기 복귀 애니메이션 재생 중이라 \(action.name) 요청을 무시합니다.")
            return
        }

        interruptPetAnimation()

        if queueYaruCommand(.action(action, isUserInteraction: isUserInteraction)) {
            return
        }

        if isUserInteraction {
            beginInteraction()
        }

        switch action {
        case .spin(let direction):
            playYaruSpin(direction: direction)
        case .jump(let height):
            playYaruJump(height: height)
        case .flip(let direction):
            playYaruFlip(direction: direction)
        case .headSpin(let direction):
            playYaruHeadSpin(direction: direction)
        case .combo(let direction, let jumpHeight):
            playYaruCombo(direction: direction, jumpHeight: jumpHeight)
        case .angry:
            playYaruAngry()
        case .pulse:
            playYaruPulse()
        case .jumpSpin:
            playYaruJumpSpin()
        case .tilt:
            playYaruTilt()
        case .smallHop:
            playYaruSmallHop()
        case .wiggle:
            playYaruWiggle()
        case .peek:
            playYaruPeek()
        }
    }

    func queueYaruCommand(_ command: YaruPendingCommand) -> Bool {
        guard yaruActionTask != nil else {
            return false
        }

        pendingYaruCommand = command
        stopYaruTouchLoop()
        print("[YaruAction]: 실행 중인 1사이클 완료 후 마지막 명령 실행 예정")
        return true
    }

    func executePendingYaruCommandIfNeeded() -> Bool {
        guard let command = pendingYaruCommand else {
            return false
        }

        pendingYaruCommand = nil

        switch command {
        case .action(let action, let isUserInteraction):
            playYaruAction(action, isUserInteraction: isUserInteraction)
        case .glide(
            let targetPosition,
            let keepsPassiveActionAllowed,
            let forceStartSound
        ):
            playGlideAnimation(
                to: targetPosition,
                keepsPassiveActionAllowed: keepsPassiveActionAllowed,
                forceStartSound: forceStartSound
            )
        case .resetPosition:
            resetPositionImmediately()
        }

        return true
    }

    func runYaruAction(
        _ action: YaruAction,
        animation: @escaping (YaruActionPose) async -> Void
    ) {
        guard yaruActionTask == nil else {
            print("[YaruAction]: \(action.name) 요청 무시 - 이미 1회성 액션 재생 중")
            return
        }

        guard let character, let motionRoot, let bobbingPivot, let yaruRoot else {
            print("[YaruAction]: \(action.name) 재생 실패 - 엔티티가 연결되지 않았습니다.")
            return
        }

        interruptAppear()
        interruptGlide()
        stopBobbingForInterrupt()
        motionRoot.transform.rotation = simd_quatf(angle: 0, axis: [0, 1, 0])
        enableCharacterBillboard()

        yaruActionTask = Task { @MainActor in
            print("[YaruAction]: \(action.name) 시작")
            let pose = YaruActionPose(
                motionRootTransform: motionRoot.transform,
                bobbingPivotTransform: bobbingPivot.transform,
                yaruRootTransform: yaruRoot.transform,
                characterTransform: character.transform,
                eyesTransform: self.eyesEntity?.transform
            )
            self.activeYaruActionPose = pose

            self.playYaruActionSound(
                from: action.soundNames(usesAltTouchSound: self.isAltTouchSoundEnabled),
                label: action.name
            )
            await animation(pose)

            guard !Task.isCancelled else {
                return
            }

            self.restoreYaruActionPose(pose)
            self.activeYaruActionPose = nil
            self.yaruActionTask = nil
            print("[YaruAction]: \(action.name) 완료")

            if self.executePendingYaruCommandIfNeeded() {
                return
            }

            if self.continueYaruTouchLoopIfNeeded() {
                return
            }

            self.transition(to: .idle, force: true)
        }
    }

    func interruptYaruAction() {
        pendingYaruCommand = nil
        stopYaruTouchLoop()
        yaruActionTask?.cancel()
        yaruActionTask = nil

        if let pose = activeYaruActionPose {
            restoreYaruActionPose(pose)
            activeYaruActionPose = nil
        }

        restoreYaruAngryAppearance()
    }

    func restoreYaruActionPose(_ pose: YaruActionPose) {
        motionRoot?.transform = pose.motionRootTransform
        bobbingPivot?.transform = pose.bobbingPivotTransform
        yaruRoot?.transform = pose.yaruRootTransform
        character?.transform = pose.characterTransform
        if let eyesTransform = pose.eyesTransform {
            eyesEntity?.transform = eyesTransform
        }

        // 캡처한 pose가 다른 애니메이션 도중의 오염된 transform일 수 있으므로,
        // 스케일만큼은 항상 connect 시점의 기준값으로 되돌린다
        restoreRestScales()
    }

    func animateYaruAction(
        duration: TimeInterval,
        update: @escaping (Float) -> Void
    ) async {
        let frameDuration: UInt64 = 16_666_667
        let startTime = Date()

        while !Task.isCancelled {
            let elapsed = Date().timeIntervalSince(startTime)
            let progress = yaruEasedProgress(
                yaruProgress(elapsed: elapsed, duration: duration)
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

    func yaruJumpOffset(progress: Float, height: Float) -> Float {
        sin(progress * .pi) * height
    }

    func yaruLightJumpOffset(progress: Float, height: Float) -> Float {
        let clampedProgress = min(max(progress, 0), 1)
        let launchProgress = min(clampedProgress / 0.38, 1)

        if clampedProgress < 0.38 {
            return height * (1 - pow(1 - launchProgress, 3))
        }

        let fallProgress = (clampedProgress - 0.38) / 0.62
        return height * pow(1 - fallProgress, 1.35)
    }

    private func yaruProgress(elapsed: TimeInterval, duration: TimeInterval) -> Double {
        guard duration > 0 else {
            return 1
        }

        return min(max(elapsed / duration, 0), 1)
    }

    private func yaruEasedProgress(_ value: Double) -> Double {
        value * value * (3 - (2 * value))
    }
}

struct YaruActionPose {
    let motionRootTransform: Transform
    let bobbingPivotTransform: Transform
    let yaruRootTransform: Transform
    let characterTransform: Transform
    let eyesTransform: Transform?

    var yaruRootOrientation: simd_quatf {
        yaruRootTransform.rotation
    }

    var yaruRootPosition: SIMD3<Float> {
        yaruRootTransform.translation
    }
}
