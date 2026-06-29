// 캐릭터 컨트롤러에게 전달되는 반응 트리거

enum CharacterReactionTrigger {
    // touch 계열 이벤트
    case touchedByHand(HandSide)
    case releasedByHand(HandSide)
    case pettedByHand(hand: HandSide, intensity: Float)
    case pettingEnded(hand: HandSide)

    // gesture 계열 이벤트
    // 캐릭터가 손 위로 따라오게 만들기 위해 Updated, Ended 추가
    case openPalmUpPresented(HandSide, palmPosition: SIMD3<Float>)
    case openPalmUpUpdated(HandSide, palmPosition: SIMD3<Float>)
    case openPalmUpEnded(HandSide)
}
