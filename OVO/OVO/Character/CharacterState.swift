enum CharacterState: Equatable {
    case idle
    case touched
    case gliding
    case petting
    case movingToHand(HandSide)
}
