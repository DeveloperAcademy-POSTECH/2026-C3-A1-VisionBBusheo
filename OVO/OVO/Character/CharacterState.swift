enum CharacterState: Equatable {
    case idle
    case touched
    case movingToHand(HandSide)
}
