// 캐릭터 interaction enum
// 인터랙션 발생 후 반환용 값

enum CharacterInteractionEvent {
    case touchBegan(hand: HandSide)
    case touchEnded(hand: HandSide)
    // 손바닥 중심 좌표 전달
    case openPalmUpDetected(hand: HandSide, palmPosition: SIMD3<Float>)
}
