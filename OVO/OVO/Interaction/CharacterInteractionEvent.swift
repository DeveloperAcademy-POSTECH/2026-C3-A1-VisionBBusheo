// 캐릭터 interaction enum
// 인터랙션 발생 후 반환용 값

enum CharacterInteractionEvent {
    case touchBegan(hand: HandSide)
    case touchEnded(hand: HandSide)
    // TODO: 손 위로 올라오는 로직 구현
    case openPalmUpDetected(hand: HandSide)
}
