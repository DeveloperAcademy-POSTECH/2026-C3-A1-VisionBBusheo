import Foundation
import RealityKit
import simd

extension CharacterController {
    func lookRotation(
        from startPosition: SIMD3<Float>,
        to targetPosition: SIMD3<Float>
    ) -> simd_quatf {
        let dummy = Entity()
        dummy.look(
            at: targetPosition,
            from: startPosition,
            relativeTo: nil
        )

        let ovoForwardCorrection = simd_quatf(
            angle: .pi,
            axis: [0, 1, 0]
        )

        dummy.removeFromParent()
        return dummy.transform.rotation * ovoForwardCorrection
    }

}
