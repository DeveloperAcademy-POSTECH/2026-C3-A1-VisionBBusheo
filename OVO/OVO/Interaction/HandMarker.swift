// Anchor Entity와 Model Entity 묶어서 관리
import RealityKit
import UIKit

struct HandMarker {
    let side: HandSide
    let anchor: AnchorEntity
    let marker: ModelEntity
    // 쓰다듬기 추적 보조 앵커 (중지 끝, 손바닥)
    let strokeAnchors: [AnchorEntity]

    var displayName: String {
        side.displayName
    }

    var defaultColor: UIColor {
        side.defaultColor
    }

    // 씬에 추가해야 하는 모든 앵커
    var allAnchors: [AnchorEntity] {
        [anchor] + strokeAnchors
    }

    // 쓰다듬기 판정에 사용할 월드 좌표들 (검지 끝 + 보조 앵커).
    // 아직 트래킹되지 않아 원점에 있는 앵커는 제외한다
    var strokePositions: [SIMD3<Float>] {
        let positions = [marker.position(relativeTo: nil)]
            + strokeAnchors.map { $0.position(relativeTo: nil) }

        return positions.filter { $0 != .zero }
    }
}

struct HandMarkers {
    let left: HandMarker
    let right: HandMarker
}
