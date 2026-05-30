// 디버그용 마커 생성

import RealityKit
import UIKit

struct PoseDebugMarkerSet {
    let palmCenter: ModelEntity
    let palmNormalEnd: ModelEntity
}

struct PoseDebugMarkers {
    let left: PoseDebugMarkerSet
    let right: PoseDebugMarkerSet

    func markerSet(for side: HandSide) -> PoseDebugMarkerSet {
        switch side {
        case .left:
            return left
        case .right:
            return right
        }
    }
}

enum DebugMarkerFactory {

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

    static func makePoseDebugMarkers() -> PoseDebugMarkers {
        let leftPalmCenter = makePalmCenterMarker(
            name: "LeftPalmCenterMarker",
            color: .systemPurple
        )

        let leftPalmNormal = makePalmNormalMarker(
            name: "LeftPalmNormalEndMarker",
            color: .orange
        )

        let rightPalmCenter = makePalmCenterMarker(
            name: "RightPalmCenterMarker",
            color: .systemPurple
        )

        let rightPalmNormal = makePalmNormalMarker(
            name: "RightPalmNormalEndMarker",
            color: .orange
        )

        return PoseDebugMarkers(
            left: PoseDebugMarkerSet(
                palmCenter: leftPalmCenter,
                palmNormalEnd: leftPalmNormal
            ),
            right: PoseDebugMarkerSet(
                palmCenter: rightPalmCenter,
                palmNormalEnd: rightPalmNormal
            )
        )
    }

    private static func makePalmCenterMarker(
        name: String,
        color: UIColor
    ) -> ModelEntity {
        let entity = ModelEntity(
            mesh: .generateSphere(radius: SceneConfig.palmCenterMarkerRadius),
            materials: [
                SimpleMaterial(color: color, isMetallic: false)
            ]
        )

        entity.name = name
        entity.position = .zero

        return entity
    }

    private static func makePalmNormalMarker(
        name: String,
        color: UIColor
    ) -> ModelEntity {
        let entity = ModelEntity(
            mesh: .generateSphere(radius: SceneConfig.palmNormalMarkerRadius),
            materials: [
                SimpleMaterial(color: color, isMetallic: false)
            ]
        )

        entity.name = name
        entity.position = .zero

        return entity
    }
}
