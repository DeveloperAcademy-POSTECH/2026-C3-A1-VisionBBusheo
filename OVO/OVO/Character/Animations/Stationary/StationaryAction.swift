import Foundation

enum StationaryTurnDirection {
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

enum StationaryFlipDirection {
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

enum StationaryAction {
    case spin(direction: StationaryTurnDirection)
    case jump(height: Float)
    case flip(direction: StationaryFlipDirection)
    case headSpin(direction: StationaryTurnDirection)
    case combo(direction: StationaryTurnDirection, jumpHeight: Float?)
    case angry
    case pulse
    case jumpSpin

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
        }
    }

    var soundNames: [String] {
        switch self {
        case .spin:
            AnimationConfig.stationarySpinSoundNames
        case .jump:
            AnimationConfig.stationaryJumpSoundNames
        case .flip:
            AnimationConfig.stationaryFlipSoundNames
        case .headSpin:
            AnimationConfig.stationaryHeadSpinSoundNames
        case .combo:
            AnimationConfig.stationaryComboSoundNames
        case .angry:
            AnimationConfig.stationaryAngrySoundNames
        case .pulse:
            AnimationConfig.stationaryPulseSoundNames
        case .jumpSpin:
            AnimationConfig.stationaryJumpSpinSoundNames
        }
    }
}
