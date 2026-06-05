import Foundation
import RealityKit
import simd

extension CharacterController {
    func playGlideAnimation(to targetPosition: SIMD3<Float>) {
        if queueYaruCommand(.glide(to: targetPosition)) {
            return
        }

        interruptAppear()
        stopTouchAnimationImmediately()
        interruptGlide()

        glideTask = Task { @MainActor in
            await runGlideAnimation(to: targetPosition)
        }
    }

    func interruptGlide() {
        glideTask?.cancel()
        glideTask = nil

        turnController?.stop()
        turnController = nil

        glideController?.stop()
        glideController = nil

        motionRoot?.stopAllAnimations()
        stopBobbingForInterrupt()
    }

    private func runGlideAnimation(to targetPosition: SIMD3<Float>) async {
        guard let motionRoot, let rootEntity else {
            print("GlideAnimation: motionRoot 또는 rootEntity가 연결되지 않았습니다.")
            return
        }

        character?.components.remove(BillboardComponent.self)
        transition(to: .gliding)
        playRandomGlideStartSound()

        let startWorldPosition = motionRoot.position(relativeTo: nil)
        let startLocalPosition = motionRoot.position
        let startRotation = motionRoot.transform.rotation
        let targetRotation = lookRotation(
            from: startWorldPosition,
            to: targetPosition
        )

        let targetLocalPosition = rootEntity.convert(
            position: targetPosition,
            from: nil
        )
        let distance = simd_distance(startWorldPosition, targetPosition)
        let minimumMoveDuration: Float = 0.1
        let moveDuration = TimeInterval(
            Swift.max(distance / AnimationConfig.glideSpeed, minimumMoveDuration)
        )

        startBobbing()

        await moveAndTurnMotionRoot(
            fromPosition: startLocalPosition,
            toPosition: targetLocalPosition,
            fromRotation: startRotation,
            toRotation: targetRotation,
            moveDuration: moveDuration,
            turnDuration: AnimationConfig.glideTurnDuration
        )

        guard !Task.isCancelled else {
            return
        }

        pauseBobbing()

        let arrivedWorldPosition = motionRoot.position(relativeTo: nil)
        let userRotation = lookRotation(
            from: arrivedWorldPosition,
            to: AnimationConfig.userLookAtPosition
        )

        await animateMotionRoot(
            from: Transform(
                scale: motionRoot.scale,
                rotation: motionRoot.transform.rotation,
                translation: motionRoot.position
            ),
            to: Transform(
                scale: motionRoot.scale,
                rotation: userRotation,
                translation: motionRoot.position
            ),
            duration: AnimationConfig.glideTurnDuration,
            controller: \CharacterController.turnController
        )

        guard !Task.isCancelled else {
            return
        }

        transition(to: .idle, force: true)
    }

    private func lookRotation(
        from startPosition: SIMD3<Float>,
        to targetPosition: SIMD3<Float>
    ) -> simd_quatf {
        let dummy = Entity()
        dummy.look(
            at: targetPosition,
            from: startPosition,
            relativeTo: nil
        )

        let ovoForwardCorrection = simd_quatf(
            angle: .pi,
            axis: [0, 1, 0]
        )

        dummy.removeFromParent()
        return dummy.transform.rotation * ovoForwardCorrection
    }

    private func animateMotionRoot(
        from startTransform: Transform,
        to endTransform: Transform,
        duration: TimeInterval,
        timing: AnimationTimingFunction = .easeInOut,
        controller keyPath: ReferenceWritableKeyPath<CharacterController, AnimationPlaybackController?>
    ) async {
        guard let motionRoot else {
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
        self[keyPath: keyPath] = nil

        if !Task.isCancelled {
            motionRoot.transform = endTransform
        }
    }

    private func moveAndTurnMotionRoot(
        fromPosition startPosition: SIMD3<Float>,
        toPosition endPosition: SIMD3<Float>,
        fromRotation startRotation: simd_quatf,
        toRotation endRotation: simd_quatf,
        moveDuration: TimeInterval,
        turnDuration: TimeInterval
    ) async {
        guard let motionRoot else {
            return
        }

        let startTime = Date()
        let frameDuration: UInt64 = 16_666_667

        while !Task.isCancelled {
            let elapsed = Date().timeIntervalSince(startTime)
            let moveProgress = progress(elapsed: elapsed, duration: moveDuration)
            let turnProgress = easedProgress(
                progress(elapsed: elapsed, duration: turnDuration)
            )

            motionRoot.position = startPosition
                + ((endPosition - startPosition) * Float(moveProgress))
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

        if !Task.isCancelled {
            motionRoot.position = endPosition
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
}
