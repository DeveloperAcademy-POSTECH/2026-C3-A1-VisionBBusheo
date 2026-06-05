import Foundation

enum TouchAnimationVariant: String, CaseIterable, Identifiable {
    case angry = "1"
    case pulse = "2"
    case jumpSpin = "3"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .angry:
            "1: Angry"
        case .pulse:
            "2: Pulse"
        case .jumpSpin:
            "3: Jump Spin"
        }
    }

    var yaruAction: YaruAction {
        switch self {
        case .angry:
            .angry
        case .pulse:
            .pulse
        case .jumpSpin:
            .jumpSpin
        }
    }
}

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
    func playTouchAnimation(variant: TouchAnimationVariant? = nil) {
        playTouchAnimation(action: variant?.yaruAction)
    }

    func playTouchAnimation(action: YaruAction?) {
        guard character != nil else {
            print("TouchAnimation: character가 연결되지 않았습니다.")
            return
        }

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

    func stopTouchAnimationImmediately(restoreAppearance: Bool = true) {
        stopYaruTouchLoop()

        if restoreAppearance {
            restoreYaruAngryAppearance()
        }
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
