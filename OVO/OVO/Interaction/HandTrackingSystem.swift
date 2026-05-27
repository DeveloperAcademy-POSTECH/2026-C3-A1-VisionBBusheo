// Hand Tracking 및 Marker 생성

import RealityKit
import UIKit

final class HandTrackingSystem {

    // 핸드 트래킹 세션 유지용 변수
    private var trackingSession: SpatialTrackingSession?

    // 핸드 트래킹 시작
    func start() async {
        // 공간 추적 세션 생성
        let session = SpatialTrackingSession()

        // 손 추적
        let configuration = SpatialTrackingSession.Configuration(
            tracking: [.hand]
        )

        // 세션이 사라지지 않도록 저장하기
        _ = await session.run(configuration)
        trackingSession = session
    }

    // 오른손/왼손 마커를 생성 후 반환
    func makeHandMarkers() -> HandMarkers {
        let left = makeHandMarker(for: .left)
        let right = makeHandMarker(for: .right)

        return HandMarkers(
            left: left,
            right: right
        )
    }

    // 전달 받은 손에 맞추어 마커 생성
    private func makeHandMarker(for side: HandSide) -> HandMarker {
        let marker = DebugMarkerFactory.makeFingerTipMarker(
            name: side.markerName,
            color: side.defaultColor
        )

        let anchor = side.makeIndexFingerAnchor()

        // 현재는 거리 기반 감지를 사용하지만, 손 anchor가 별도 physics simulation에 묶이지 않도록 유지
        anchor.anchoring.physicsSimulation = .none

        anchor.addChild(marker)

        return HandMarker(
            side: side,
            anchor: anchor,
            marker: marker
        )
    }
}
