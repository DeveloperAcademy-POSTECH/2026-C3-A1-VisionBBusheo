import Foundation

enum YaruTurnDirection {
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

enum YaruFlipDirection {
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

enum YaruAction {
    case spin(direction: YaruTurnDirection)
    case jump(height: Float)
    case flip(direction: YaruFlipDirection)
    case headSpin(direction: YaruTurnDirection)
    case combo(direction: YaruTurnDirection, jumpHeight: Float?)
    case angry
    case pulse
    case jumpSpin
    case tilt
    case smallHop
    case wiggle
    case peek

    static let passiveActions: [YaruAction] = [
        .tilt,
        .smallHop,
        .wiggle,
        .peek
    ]

    static func randomPassiveAction() -> YaruAction {
        passiveActions.randomElement() ?? .tilt
    }

    var name: String {
        switch self {
        case .spin:
            "spin"
        case .jump:
            "jump"
        case .flip:
            "flip"
        case .headSpin:
            "headSpin"
        case .combo:
            "combo"
        case .angry:
            "angry"
        case .pulse:
            "pulse"
        case .jumpSpin:
            "jumpSpin"
        case .tilt:
            "tilt"
        case .smallHop:
            "smallHop"
        case .wiggle:
            "wiggle"
        case .peek:
            "peek"
        }
    }

    var soundNames: [String] {
        switch self {
        case .spin:
            AnimationConfig.yaruSpinSoundNames
        case .jump:
            AnimationConfig.yaruJumpSoundNames
        case .flip:
            AnimationConfig.yaruFlipSoundNames
        case .headSpin:
            AnimationConfig.yaruHeadSpinSoundNames
        case .combo:
            AnimationConfig.yaruComboSoundNames
        case .angry:
            AnimationConfig.yaruAngrySoundNames
        case .pulse:
            AnimationConfig.yaruPulseSoundNames
        case .jumpSpin:
            AnimationConfig.yaruJumpSpinSoundNames
        case .tilt:
            AnimationConfig.yaruTiltSoundNames
        case .smallHop:
            AnimationConfig.yaruSmallHopSoundNames
        case .wiggle:
            AnimationConfig.yaruWiggleSoundNames
        case .peek:
            AnimationConfig.yaruPeekSoundNames
        }
    }
}
