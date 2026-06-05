import Foundation

enum AnimationConfig {
    static let bobbingAmplitude: Float = 0.05
    static let bobbingDuration: TimeInterval = 1.2

    static let glideSpeed: Float = 0.35
    static let glideTurnDuration: TimeInterval = 0.35
    static let userLookAtPosition: SIMD3<Float> = [0, 1.2, 0]
    static let touchLookAtUserDuration: TimeInterval = 0.2

    static let appearRiseHeight: Float = 0.2
    static let appearGrowDuration: TimeInterval = 0.35
    static let appearSettleDuration: TimeInterval = 0.18

    static let stationarySpinDuration: TimeInterval = 0.7
    static let stationaryJumpDuration: TimeInterval = 0.55
    static let stationaryFlipRiseHeight: Float = 0.05
    static let stationaryFlipDuration: TimeInterval = 0.8
    static let stationaryHeadSpinPitchDuration: TimeInterval = 0.28
    static let stationaryHeadSpinYawDuration: TimeInterval = 0.8
    static let stationaryHeadSpinJumpHeight: Float = 0.025
    static let stationaryComboJumpHeight: Float = 0.07
    static let stationaryComboDuration: TimeInterval = 0.85
    static let stationarySpinSoundNames = ["OVO_sound_effect_0.mp3"]
    static let stationaryJumpSoundNames = ["OVO_sound_effect_1.mp3"]
    static let stationaryFlipSoundNames = ["OVO_sound_effect_2.mp3"]
    static let stationaryHeadSpinSoundNames = ["OVO_sound_effect_3.mp3"]
    static let stationaryComboSoundNames = ["OVO_sound_effect_4.mp3"]
    static let stationaryAngrySoundNames = ["OVO_sound_effect_5.mp3"]
    static let stationaryPulseSoundNames = ["OVO_sound_effect_6.mp3"]
    static let stationaryJumpSpinSoundNames = ["OVO_sound_effect_7.mp3"]

    static let defaultTouchAnimationVariant: TouchAnimationVariant = .reaction
}
