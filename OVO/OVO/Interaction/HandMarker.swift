// Anchor Entity와 Model Entity 묶어서 관리
import RealityKit
import UIKit

struct HandMarker {
    let side: HandSide
    let anchor: AnchorEntity
    let marker: ModelEntity

    var displayName: String {
        side.displayName
    }

    var defaultColor: UIColor {
        side.defaultColor
    }
}

struct HandMarkers {
    let left: HandMarker
    let right: HandMarker
}
