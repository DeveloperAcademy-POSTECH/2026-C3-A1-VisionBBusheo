import Foundation
import RealityKit
import simd

extension CharacterController {
    func playGlideAnimation(
        to targetPosition: SIMD3<Float>,
        keepsPassiveActionAllowed: Bool = false,
        forceStartSound: Bool? = nil
    ) {
        guard !isPetReleasePlaying else {
            print("[Glide]: 쓰다듬기 복귀 애니메이션 재생 중이라 글라이드를 무시합니다.")
            return
        }

        if queueYaruCommand(
            .glide(
                to: targetPosition,
                keepsPassiveActionAllowed: keepsPassiveActionAllowed,
                forceStartSound: forceStartSound
            )
        ) {
            return
        }

        beginInteraction(keepsPassiveActionAllowed: keepsPassiveActionAllowed)

        interruptAppear()
        stopTouchAnimationImmediately()
        interruptPetAnimation()
        interruptGlide()

        let runID = makeGlideRunID()
        glideTask = Task { @MainActor in
            await runGlideAnimation(
                to: targetPosition,
                forceStartSound: forceStartSound,
                runID: runID
            )
        }
    }

    func interruptGlide() {
        invalidateGlideRun()
        glideTask?.cancel()
        glideTask = nil

        turnController?.stop()
        turnController = nil

        motionRoot?.stopAllAnimations()
        stopBobbingForInterrupt()
    }

    private func runGlideAnimation(
        to targetPosition: SIMD3<Float>,
        forceStartSound: Bool?,
        runID: Int
    ) async {
        guard let rootEntity, let motionRoot else {
            print("GlideAnimation: rootEntity 또는 motionRoot가 연결되지 않았습니다.")
            finishGlideRunIfCurrent(runID)
            return
        }

        let shouldPlayStartSound = forceStartSound ?? shouldPlayGlideStartSound()

        guard isCurrentGlideRun(runID) else {
            return
        }

        absorbMotionRootTranslationIntoRoot()
        disableCharacterBillboard()
        transition(to: .gliding)

        if shouldPlayStartSound {
            playRandomGlideStartSound()
        } else {
            print("[캐릭터 행동]: 글라이드 중 새 목표 수신, 시작음 생략")
        }

        let startWorldPosition = rootEntity.position(relativeTo: nil)
        let startRootPosition = rootEntity.position
        let startRotation = motionRoot.transform.rotation
        let targetRotation = lookRotation(
            from: startWorldPosition,
            to: targetPosition
        )

        let targetRootPosition = rootEntity.parent?.convert(
            position: targetPosition,
            from: nil
        ) ?? targetPosition
        let distance = simd_distance(startWorldPosition, targetPosition)
        let minimumMoveDuration: Float = 0.1
        let moveDuration = TimeInterval(
            Swift.max(distance / AnimationConfig.glideSpeed, minimumMoveDuration)
        )

        startBobbing()

        await moveRootAndTurnMotionRoot(
            fromRootPosition: startRootPosition,
            toRootPosition: targetRootPosition,
            fromRotation: startRotation,
            toRotation: targetRotation,
            moveDuration: moveDuration,
            turnDuration: AnimationConfig.glideTurnDuration,
            runID: runID
        )

        guard !Task.isCancelled,
              isCurrentGlideRun(runID)
        else {
            finishGlideRunIfCurrent(runID)
            return
        }

        pauseBobbing()

        await animateMotionRoot(
            from: Transform(
                scale: motionRoot.scale,
                rotation: motionRoot.transform.rotation,
                translation: .zero
            ),
            to: Transform(
                scale: motionRoot.scale,
                rotation: simd_quatf(angle: 0, axis: [0, 1, 0]),
                translation: .zero
            ),
            duration: AnimationConfig.glideTurnDuration,
            controller: \CharacterController.turnController,
            runID: runID
        )

        guard !Task.isCancelled,
              isCurrentGlideRun(runID)
        else {
            finishGlideRunIfCurrent(runID)
            return
        }

        finishGlideRunIfCurrent(runID)
        transition(to: .idle, force: true)
    }

    func absorbMotionRootTranslationIntoRoot() {
        guard let rootEntity, let motionRoot else {
            return
        }

        let motionRootWorldPosition = motionRoot.position(relativeTo: nil)
        rootEntity.setPosition(motionRootWorldPosition, relativeTo: nil)
        motionRoot.position = .zero
    }

    private func animateMotionRoot(
        from startTransform: Transform,
        to endTransform: Transform,
        duration: TimeInterval,
        timing: AnimationTimingFunction = .easeInOut,
        controller keyPath: ReferenceWritableKeyPath<CharacterController, AnimationPlaybackController?>,
        runID: Int
    ) async {
        guard let motionRoot else {
            return
        }

        guard isCurrentGlideRun(runID) else {
            return
        }

        let animation = FromToByAnimation<Transform>(
            name: "glide",
            from: startTransform,
            to: endTransform,
            duration: duration,
            timing: timing,
            bindTarget: .transform
        )

        guard let resource = try? AnimationResource.generate(with: animation) else {
            print("GlideAnimation: animation resource 생성 실패")
            return
        }

        self[keyPath: keyPath] = motionRoot.playAnimation(resource)
        await sleepForAnimation(duration: duration)

        guard !Task.isCancelled,
              isCurrentGlideRun(runID)
        else {
            return
        }

        self[keyPath: keyPath] = nil
        motionRoot.transform = endTransform
    }

    private func moveRootAndTurnMotionRoot(
        fromRootPosition startRootPosition: SIMD3<Float>,
        toRootPosition endRootPosition: SIMD3<Float>,
        fromRotation startRotation: simd_quatf,
        toRotation endRotation: simd_quatf,
        moveDuration: TimeInterval,
        turnDuration: TimeInterval,
        runID: Int
    ) async {
        guard let rootEntity, let motionRoot else {
            return
        }

        let startTime = Date()
        let frameDuration: UInt64 = 16_666_667

        while !Task.isCancelled {
            guard isCurrentGlideRun(runID) else {
                return
            }

            let elapsed = Date().timeIntervalSince(startTime)
            let moveProgress = progress(elapsed: elapsed, duration: moveDuration)
            let turnProgress = easedProgress(
                progress(elapsed: elapsed, duration: turnDuration)
            )

            rootEntity.position = startRootPosition
                + ((endRootPosition - startRootPosition) * Float(moveProgress))
            motionRoot.orientation = simd_slerp(
                startRotation,
                endRotation,
                Float(turnProgress)
            )

            guard moveProgress < 1 else {
                break
            }

            do {
                try await Task.sleep(nanoseconds: frameDuration)
            } catch {
                return
            }
        }

        if !Task.isCancelled,
           isCurrentGlideRun(runID) {
            rootEntity.position = endRootPosition
            motionRoot.position = .zero
            motionRoot.orientation = endRotation
        }
    }

    private func progress(elapsed: TimeInterval, duration: TimeInterval) -> Double {
        guard duration > 0 else {
            return 1
        }

        return min(max(elapsed / duration, 0), 1)
    }

    private func easedProgress(_ value: Double) -> Double {
        value * value * (3 - (2 * value))
    }

    private func sleepForAnimation(duration: TimeInterval) async {
        let nanoseconds = UInt64(max(duration, 0) * 1_000_000_000)

        do {
            try await Task.sleep(nanoseconds: nanoseconds)
        } catch {
            // Cancellation is handled by the caller through Task.isCancelled.
        }
    }

    private func makeGlideRunID() -> Int {
        glideRunID += 1
        return glideRunID
    }

    private func invalidateGlideRun() {
        glideRunID += 1
    }

    private func isCurrentGlideRun(_ runID: Int) -> Bool {
        glideRunID == runID
    }

    private func finishGlideRunIfCurrent(_ runID: Int) {
        guard isCurrentGlideRun(runID) else {
            return
        }

        glideTask = nil
    }
}
