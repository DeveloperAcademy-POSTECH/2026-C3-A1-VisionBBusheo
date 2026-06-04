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

    static let defaultTouchAnimationVariant: TouchAnimationVariant = .reaction
}
