// 왼손, 오른손에 따라 앵커를 만드는 코드

import RealityKit
import UIKit

enum HandSide: Equatable {
    // enum으로 왼손과 오른손을 구분하여 안전하게 관리하기
    case left
    case right

    // 로그용 이름
    var displayName: String {
        switch self {
        case .left:
            return "왼손"
        case .right:
            return "오른손"
        }
    }

    // 손가락 끝 마커 Entity의 이름
    var markerName: String {
        switch self {
        case .left:
            return "LeftIndexFingerTipMarker"
        case .right:
            return "RightIndexFingerTipMarker"
        }
    }

    // 손에 맞추어 마커 색상 분리
    var defaultColor: UIColor {
        switch self {
        case .left:
            return .blue
        case .right:
            return .green
        }
    }

    // 손에 맞추어 앵커 생성
    func makeIndexFingerAnchor() -> AnchorEntity {
        #if targetEnvironment(simulator)
        let anchor = AnchorEntity(world: .zero)

        switch self {
        case .left:
            anchor.name = "SimulatorLeftHandAnchor"

        case .right:
            anchor.name = "SimulatorRightHandAnchor"
        }

        return anchor
        #else
        switch self {
        case .left:
            return AnchorEntity(
                .hand(.left, location: .indexFingerTip),
                trackingMode: .continuous
            )

        case .right:
            return AnchorEntity(
                .hand(.right, location: .indexFingerTip),
                trackingMode: .continuous
            )
        }
        #endif
    }
}
