import RealityKit

extension CharacterController {
    func playIdleAnimation() {
        guard billboardRoot != nil else {
            print("IdleAnimation: billboardRoot가 연결되지 않았습니다.")
            return
        }

        enableCharacterBillboard()
        startBobbing()

        print("[Idle]: bobbing과 billboard 적용")
    }
}
