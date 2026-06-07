import Foundation

enum YaruActionSelectionMode {
    case random
    case touchCount
    case fixed(YaruAction)
}

struct YaruActionSelector {
    private let touchActions: [YaruAction] = [
        .spin(direction: .clockwise),
        .jump(height: AnimationConfig.yaruComboJumpHeight),
        .flip(direction: .front),
        .headSpin(direction: .clockwise),
        .combo(direction: .counterClockwise, jumpHeight: nil),
        .angry,
        .pulse,
        .jumpSpin
    ]

    private let touchSequenceActions: [YaruAction] = [
        .pulse,
        .spin(direction: .clockwise),
        .jumpSpin,
        .headSpin(direction: .clockwise),
        .angry
    ]

    func select(mode: YaruActionSelectionMode, touchCount: Int) -> YaruAction {
        switch mode {
        case .random:
            touchActions.randomElement() ?? .angry
        case .touchCount:
            touchActions[touchCount % touchActions.count]
        case .fixed(let action):
            action
        }
    }

    func selectTouchSequenceAction(touchNumber: Int) -> YaruAction {
        let index = max(touchNumber - 1, 0)
        return touchSequenceActions[index % touchSequenceActions.count]
    }
}
