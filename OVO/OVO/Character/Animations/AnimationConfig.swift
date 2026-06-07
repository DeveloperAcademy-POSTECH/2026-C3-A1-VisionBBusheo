import Foundation

enum AnimationConfig {
    static let touchSequenceContinueDuration: TimeInterval = 5
    static let touchSequenceResetCount = 5
    static let inactivityReturnDelay: TimeInterval = 60

    static let bobbingAmplitude: Float = 0.05
    static let bobbingDuration: TimeInterval = 1.2

    static let glideSpeed: Float = 0.35
    static let glideTurnDuration: TimeInterval = 0.35

    static let appearRiseHeight: Float = 0.2
    static let appearGrowDuration: TimeInterval = 0.35
    static let appearSettleDuration: TimeInterval = 0.18

    static let yaruSpinDuration: TimeInterval = 0.7
    static let yaruJumpDuration: TimeInterval = 0.55
    static let yaruFlipRiseHeight: Float = 0.05
    static let yaruFlipDuration: TimeInterval = 0.8
    static let yaruHeadSpinPitchDuration: TimeInterval = 0.28
    static let yaruHeadSpinYawDuration: TimeInterval = 0.8
    static let yaruHeadSpinJumpHeight: Float = 0.025
    static let yaruComboJumpHeight: Float = 0.07
    static let yaruComboDuration: TimeInterval = 0.85
    static let yaruSpinSoundNames = ["여자!.mp3"]
    static let yaruJumpSoundNames = ["옵.mp3"]
    static let yaruFlipSoundNames = ["싸나에.mp3"]
    static let yaruHeadSpinSoundNames = ["ㅔㅔㅔㅔㅔ.mp3"]
    static let yaruComboSoundNames = ["낮에는_따사로운.mp3"]
    static let yaruAngrySoundNames = ["띠엠_거얼.mp3"]
    static let yaruPulseSoundNames = ["울퉁불퉁.mp3"]
    static let yaruJumpSpinSoundNames = ["인간적인.mp3"]
}
