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
        soundNames(usesAltTouchSound: false)
    }

    func soundNames(usesAltTouchSound: Bool) -> [String] {
        if usesAltTouchSound {
            switch self {
            case .pulse:
                return AnimationConfig.altTouchPulseSoundNames
            case .spin:
                return AnimationConfig.altTouchSpinSoundNames
            case .jumpSpin:
                return AnimationConfig.altTouchJumpSpinSoundNames
            case .headSpin:
                return AnimationConfig.altTouchHeadSpinSoundNames
            case .angry:
                return AnimationConfig.altTouchAngrySoundNames
            default:
                break
            }
        }

        switch self {
        case .spin:
            return AnimationConfig.yaruSpinSoundNames
        case .jump:
            return AnimationConfig.yaruJumpSoundNames
        case .flip:
            return AnimationConfig.yaruFlipSoundNames
        case .headSpin:
            return AnimationConfig.yaruHeadSpinSoundNames
        case .combo:
            return AnimationConfig.yaruComboSoundNames
        case .angry:
            return AnimationConfig.yaruAngrySoundNames
        case .pulse:
            return AnimationConfig.yaruPulseSoundNames
        case .jumpSpin:
            return AnimationConfig.yaruJumpSpinSoundNames
        case .tilt:
            return AnimationConfig.yaruTiltSoundNames
        case .smallHop:
            return AnimationConfig.yaruSmallHopSoundNames
        case .wiggle:
            return AnimationConfig.yaruWiggleSoundNames
        case .peek:
            return AnimationConfig.yaruPeekSoundNames
        }
    }
}
