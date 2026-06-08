// 캐릭터 컨트롤러에게 전달되는 반응 트리거

enum CharacterReactionTrigger {
    // touch 계열 이벤트
    case touchedByHand(HandSide)
    case releasedByHand(HandSide)

    // gesture 계열 이벤트
    case openPalmUpPresented(HandSide, palmPosition: SIMD3<Float>)
    case openPalmUpUpdated(HandSide, palmPosition: SIMD3<Float>)
    case openPalmUpEnded(HandSide)
}
