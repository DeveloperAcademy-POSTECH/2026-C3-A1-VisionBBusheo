import Foundation

@MainActor
private final class TouchYaruRuntime {
    var isTouching = false
    var touchCount = 0
    var selector = YaruActionSelector()
    var selectionMode: YaruActionSelectionMode = .random
}

@MainActor
private var touchYaruRuntimes: [ObjectIdentifier: TouchYaruRuntime] = [:]

extension CharacterController {
    func playTouchAnimation(action: YaruAction? = nil) {
        guard character != nil else {
            print("TouchAnimation: character가 연결되지 않았습니다.")
            return
        }

        guard !isPetReleasePlaying else {
            print("[Touch]: 쓰다듬기 복귀 애니메이션 재생 중이라 터치를 무시합니다.")
            return
        }

        interruptPetAnimation()
        beginInteraction()

        let runtime = touchYaruRuntime()
        runtime.isTouching = true

        if let action {
            runtime.selectionMode = .fixed(action)
        } else {
            runtime.selectionMode = .random
        }

        guard yaruActionTask == nil else {
            print("[Touch]: Yaru 1사이클 재생 중, 현재 사이클 완료 후 터치 루프 유지")
            return
        }

        playNextYaruTouchCycle()
    }

    func releaseTouchAnimation() {
        stopYaruTouchLoop()

        guard yaruActionTask == nil else {
            print("[Touch]: 터치 해제 감지, Yaru 1사이클 완료 후 복귀 예정")
            return
        }

        transition(to: .idle, force: true)
    }

    func stopTouchAnimationImmediately() {
        stopYaruTouchLoop()
        restoreYaruAngryAppearance()
    }

    func stopYaruTouchLoop() {
        touchYaruRuntime().isTouching = false
    }

    func continueYaruTouchLoopIfNeeded() -> Bool {
        let runtime = touchYaruRuntime()

        guard runtime.isTouching else {
            return false
        }

        playNextYaruTouchCycle()
        return true
    }

    private func playNextYaruTouchCycle() {
        let runtime = touchYaruRuntime()
        let action = runtime.selector.select(
            mode: runtime.selectionMode,
            touchCount: runtime.touchCount
        )

        runtime.touchCount += 1
        transition(to: .touched, force: true)
        playYaruAction(action)
        print("[Touch]: Yaru action 선택 \(action.name)")
    }

    private func touchYaruRuntime() -> TouchYaruRuntime {
        let id = ObjectIdentifier(self)

        if let runtime = touchYaruRuntimes[id] {
            return runtime
        }

        let runtime = TouchYaruRuntime()
        touchYaruRuntimes[id] = runtime
        return runtime
    }
}
