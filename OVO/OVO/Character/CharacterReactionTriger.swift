// 캐릭터 컨트롤러에게 전달되는 반응 트리거

enum CharacterReactionTrigger {
    case touchedByHand(HandSide)
    case releasedByHand(HandSide)
    case openPalmUpPresented(HandSide, palmPosition: SIMD3<Float>)
}
