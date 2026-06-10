import Foundation

enum AnimationConfig {
    static let touchSequenceContinueDuration: TimeInterval = 5
    static let touchSequenceResetCount = 5
    static let inactivityReturnDelay: TimeInterval = 60
    static let passiveActionMinDelay: TimeInterval = 10
    static let passiveActionMaxDelay: TimeInterval = 15

    static let bobbingAmplitude: Float = 0.04
    static let bobbingDuration: TimeInterval = 1.2

    static let glideSpeed: Float = 0.35
    static let glideTurnDuration: TimeInterval = 0.35

    static let appearRiseHeight: Float = 0.2
    static let appearGrowDuration: TimeInterval = 0.35
    static let appearSettleDuration: TimeInterval = 0.18
    static let appearConfettiYOffset: Float = 0.02
    static let appearConfettiEmitterRadius: Float = 0.04
    static let appearConfettiEmitDuration: TimeInterval = 0.25
    static let appearConfettiCleanupDelay: TimeInterval = 2.0
    static let appearConfettiSpeed: Float = 0.25
    static let appearConfettiSpeedVariation: Float = 0.18
    static let appearConfettiBurstCount = 36
    static let appearConfettiLifeSpan: TimeInterval = 1.2
    static let appearConfettiLifeSpanVariation: TimeInterval = 0.35
    static let appearConfettiParticleSize: Float = 0.01
    static let appearConfettiParticleSizeVariation: Float = 0.004
    static let appearConfettiGravity: Float = -0.16
    static let appearConfettiAngularSpeedVariation: Float = 10
    static let appearConfettiPieceCount = 18
    static let appearConfettiPieceDuration: TimeInterval = 1.45
    static let appearConfettiPieceWidth: Float = 0.024
    static let appearConfettiPieceHeight: Float = 0.010
    static let appearConfettiPieceDepth: Float = 0.0012
    static let appearConfettiPieceSpreadRadius: Float = 0.20
    static let appearConfettiPieceLiftHeight: Float = 0.12
    static let appearConfettiPieceFallHeight: Float = 0.26
    static let appearConfettiPieceEndAlpha: Float = 0.00
    static let appearConfettiPiecePopProgress: Float = 0.28
    static let appearConfettiPieceFadeStartProgress: Float = 0.62
    static let appearConfettiPieceRemovalProgress: Float = 0.9

    static let yaruSpinDuration: TimeInterval = 0.7
    static let yaruJumpDuration: TimeInterval = 0.48
    static let yaruFlipRiseHeight: Float = 0.05
    static let yaruFlipDuration: TimeInterval = 0.8
    static let yaruHeadSpinPitchDuration: TimeInterval = 0.36
    static let yaruHeadSpinYawDuration: TimeInterval = 1.45
    static let yaruHeadSpinTurnCount: Float = 3
    static let yaruHeadSpinJumpHeight: Float = 0.025
    static let yaruComboJumpHeight: Float = 0.07
    static let yaruComboDuration: TimeInterval = 0.85
    static let yaruTiltAngle: Float = 8 * Float.pi / 180
    static let yaruTiltDuration: TimeInterval = 0.75
    static let yaruSmallHopHeight: Float = 0.025
    static let yaruSmallHopDuration: TimeInterval = 0.45
    static let yaruWiggleAngle: Float = 5 * Float.pi / 180
    static let yaruWiggleDuration: TimeInterval = 0.65
    static let yaruPeekDistance: Float = 0.025
    static let yaruPeekYawAngle: Float = 10 * Float.pi / 180
    static let yaruPeekRollAngle: Float = 7 * Float.pi / 180
    static let yaruPeekDuration: TimeInterval = 0.7
    static let yaruSpinSoundNames = ["ovo_sound2.mp3"]
    static let yaruJumpSoundNames = ["ovo_sound1.mp3"]
    static let yaruFlipSoundNames = ["ovo_sound6.wav"]
    static let yaruHeadSpinSoundNames = ["ovo_sound9.wav"]
    static let yaruComboSoundNames = ["ovo_sound1.mp3"]
    static let yaruAngrySoundNames = ["ovo_sound10.wav"]
    static let yaruPulseSoundNames = ["ovo_sound2.mp3"]
    static let yaruJumpSpinSoundNames = ["ovo_sound3.mp3"]
    static let altTouchPulseSoundNames = ["울퉁불퉁.mp3"]
    static let altTouchSpinSoundNames = ["인간적인.mp3"]
    static let altTouchJumpSpinSoundNames = ["여자!.mp3"]
    static let altTouchHeadSpinSoundNames = ["ㅔㅔㅔㅔㅔ.mp3"]
    static let altTouchAngrySoundNames = ["띠엠_거얼.mp3"]
    static let yaruPassiveSoundNames = ["ovo_sound8.wav", "ovo_sound4.wav"]
    static let yaruTiltSoundNames = yaruPassiveSoundNames
    static let yaruSmallHopSoundNames = yaruPassiveSoundNames
    static let yaruWiggleSoundNames = yaruPassiveSoundNames
    static let yaruPeekSoundNames = yaruPassiveSoundNames
}
