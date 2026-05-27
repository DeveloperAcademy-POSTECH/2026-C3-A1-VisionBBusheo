// 마커 색상 변경 편의용 extension

import RealityKit
import UIKit

extension ModelEntity {

    func setColor(_ color: UIColor) {
        model?.materials = [
            SimpleMaterial(color: color, isMetallic: false)
        ]
    }
}
