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

    // 쓰다듬기 추적 보조 앵커 (중지 끝, 손바닥).
    // 손바닥으로 쓰다듬는 동작에서 검지 끝이 범위를 벗어나도 추적을 유지한다
    func makeStrokeAnchors() -> [AnchorEntity] {
        #if targetEnvironment(simulator)
        return []
        #else
        let chirality: AnchoringComponent.Target.Chirality =
            self == .left ? .left : .right

        let middleFingerTip = AnchorEntity(
            .hand(chirality, location: .joint(for: .middleFingerTip)),
            trackingMode: .continuous
        )

        let palm = AnchorEntity(
            .hand(chirality, location: .palm),
            trackingMode: .continuous
        )

        return [middleFingerTip, palm]
        #endif
    }
}
