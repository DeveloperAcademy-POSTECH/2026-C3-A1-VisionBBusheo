import ARKit
import RealityKit
import QuartzCore

/// 사용자(디바이스) 머리의 월드 위치를 추적해 제공하는 프로바이더
@MainActor
final class WorldPositionProvider {

    private let session = ARKitSession()
    private let worldTracking = WorldTrackingProvider()
    private var isRunning = false

    /// world tracking 시작 (앱 생애 1회 호출로 충분)
    func start() async {
        guard !isRunning else { return }
        guard WorldTrackingProvider.isSupported else {
            print("[World] WorldTrackingProvider 미지원")
            return
        }
        do {
            try await session.run([worldTracking])
            isRunning = true
            print("[World] world tracking 시작")
        } catch {
            print("[World] 시작 실패: \(error)")
        }
    }

    /// 현재 디바이스(머리)의 월드 트랜스폼. 준비 안 됐으면 nil
    func currentDeviceTransform() -> simd_float4x4? {
        guard let anchor = worldTracking.queryDeviceAnchor(atTimestamp: CACurrentMediaTime())
        else { return nil }
        return anchor.originFromAnchorTransform
    }

    /// full 씬을 사용자 현재 수평 위치 기준으로 재배치.
    /// 높이(y)는 모델 기준(defaultPosition.y)을 유지해 반구 바닥이 흔들리지 않게 함.
    func reposition(_ entity: Entity, defaultPosition: SIMD3<Float>) {
        guard let transform = currentDeviceTransform() else {
            print("[World] 디바이스 위치 못 구함 → 기본 위치 사용")
            entity.position = defaultPosition
            return
        }
        let devicePos = transform.columns.3
        entity.position = SIMD3<Float>(devicePos.x, defaultPosition.y, devicePos.z)
        print("[World] full 씬 재배치: \(entity.position)")
    }
}
