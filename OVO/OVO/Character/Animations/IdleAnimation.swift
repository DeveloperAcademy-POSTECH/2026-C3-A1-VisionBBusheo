import RealityKit

extension CharacterController {
    func playIdleAnimation() {
        guard let character else {
            print("IdleAnimation: character가 연결되지 않았습니다.")
            return
        }

        character.components.set(billboard)
        startBobbing()

        print("[Idle]: bobbing과 billboard 적용")
    }
}
