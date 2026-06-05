import RealityKit

extension CharacterController {
    func enableCharacterBillboard() {
        character?.components.remove(BillboardComponent.self)
        billboardRoot?.components.set(billboard)
    }

    func disableCharacterBillboard() {
        character?.components.remove(BillboardComponent.self)
        billboardRoot?.components.remove(BillboardComponent.self)
    }
}
