import Foundation

enum StationaryActionSelectionMode {
    case random
    case touchCount
    case fixed(StationaryAction)
}

struct StationaryActionSelector {
    private let touchActions: [StationaryAction] = [
        .spin(direction: .clockwise),
        .jump(height: AnimationConfig.stationaryComboJumpHeight),
        .flip(direction: .front),
        .headSpin(direction: .clockwise),
        .combo(direction: .counterClockwise, jumpHeight: nil),
        .angry,
        .pulse,
        .jumpSpin
    ]

    func select(mode: StationaryActionSelectionMode, touchCount: Int) -> StationaryAction {
        switch mode {
        case .random:
            touchActions.randomElement() ?? .angry
        case .touchCount:
            touchActions[touchCount % touchActions.count]
        case .fixed(let action):
            action
        }
    }
}
