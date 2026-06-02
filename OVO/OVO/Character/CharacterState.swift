enum CharacterState: Equatable {
    case idle
    case touched
    case gliding
    case movingToHand(HandSide)
}
