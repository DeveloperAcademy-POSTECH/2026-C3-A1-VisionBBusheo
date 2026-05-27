// 디버그용 마커 생성

import RealityKit
import UIKit

enum DebugMarkerFactory {

    // 캐릭터 중심점 마커 생성
    static func makeTouchDebugMarker() -> ModelEntity {
        let entity = ModelEntity(
            mesh: .generateSphere(radius: SceneConfig.touchDebugMarkerRadius),
            materials: [
                SimpleMaterial(color: .red, isMetallic: false)
            ]
        )

        entity.name = "TouchDebugMarker"
        entity.position = .zero

        return entity
    }

    // 손 끝 마커 생성
    static func makeFingerTipMarker(
        name: String,
        color: UIColor
    ) -> ModelEntity {
        let entity = ModelEntity(
            mesh: .generateSphere(radius: SceneConfig.fingerTipMarkerRadius),
            materials: [
                SimpleMaterial(color: color, isMetallic: false)
            ]
        )

        entity.name = name
        entity.position = .zero

        return entity
    }
}
