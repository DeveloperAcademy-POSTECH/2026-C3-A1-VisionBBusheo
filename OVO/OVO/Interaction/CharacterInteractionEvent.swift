// 캐릭터 interaction enum
// 인터랙션 발생 후 반환용 값

enum CharacterInteractionEvent {
    // touch 계열 이벤트
    case touchBegan(hand: HandSide)
    case touchEnded(hand: HandSide)
    case pettingDetected(hand: HandSide, intensity: Float)
    case pettingEnded(hand: HandSide)
    // gesture 계열 이벤트
    case openPalmUpDetected(hand: HandSide, palmPosition: SIMD3<Float>)
    case openPalmUpUpdated(hand: HandSide, palmPosition: SIMD3<Float>)
    case openPalmUpEnded(hand: HandSide)
}
