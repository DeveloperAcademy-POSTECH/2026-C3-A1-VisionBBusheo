import Foundation
import Testing
import simd
@testable import InteractionCore

/// PettingGestureState 단위 테스트.
/// 분해된 접선/반경 이동을 직접 공급한다 (60fps 가정)
private final class PettingHarness {
    let clock = ManualClock()
    let state: PettingGestureState

    init(tuning: InteractionTuning = InteractionTuning()) {
        state = PettingGestureState(tuning: tuning, now: clock.now)
    }

    @discardableResult
    func frame(
        tangential: SIMD3<Float> = .zero,
        radial: Float = 0
    ) -> Float? {
        clock.advance(by: 1.0 / 60.0)
        return state.update(
            tangentialMovement: tangential,
            radialDelta: radial
        )
    }

    /// 일정 시간 동안 접선 이동을 지속 (프레임당 4mm)
    func stroke(
        direction: SIMD3<Float>,
        frames: Int,
        stepLength: Float = 0.004
    ) -> [Float] {
        var detections: [Float] = []

        for _ in 0..<frames {
            if let intensity = frame(tangential: direction * stepLength) {
                detections.append(intensity)
            }
        }

        return detections
    }
}

@Suite("PettingGestureState: 스트로크 누적")
struct PettingGestureStateTests {

    @Test("왕복 2회 스트로크는 최소 지속시간과 누적을 채우면 확정된다")
    func twoReversalStrokeFires() {
        let harness = PettingHarness()

        // 오른쪽 4cm + 왼쪽 4cm + 오른쪽 4cm = 반전 2회, 누적 12cm, 0.5초
        var detections = harness.stroke(direction: [1, 0, 0], frames: 10)
        detections += harness.stroke(direction: [-1, 0, 0], frames: 10)
        detections += harness.stroke(direction: [1, 0, 0], frames: 10)

        #expect(detections.count == 1)
        #expect(harness.state.isPettingActive)
    }

    @Test("단방향 스트로크는 길어도 쓰다듬기로 확정되지 않는다")
    func singleStrokeDoesNotFire() {
        let harness = PettingHarness()

        // 20cm 단방향이어도 반전이 없으면 미확정
        let detections = harness.stroke(direction: [1, 0, 0], frames: 50)
        #expect(detections.isEmpty)
        #expect(!harness.state.isPettingActive)
    }

    @Test("최소 지속시간 전에는 누적이 충분해도 확정되지 않는다")
    func minimumDurationIsRequired() {
        let harness = PettingHarness()

        // 프레임당 1cm씩 10프레임 = 10cm, 하지만 0.166초
        let fast = harness.stroke(
            direction: [1, 0, 0],
            frames: 10,
            stepLength: 0.01
        )

        #expect(fast.isEmpty)
    }

    @Test("반경 이동이 우세하면 확정되지 않는다 (찌르기 왕복 배제)")
    func radialDominanceBlocksDetection() {
        let harness = PettingHarness()

        // 접선 4mm + 반경 6mm씩 30프레임: 접선 12cm, 반경 18cm
        for _ in 0..<30 {
            let result = harness.frame(
                tangential: [0.004, 0, 0],
                radial: 0.006
            )
            #expect(result == nil)
        }
    }

    @Test("손 떨림 수준의 미세 왕복은 방향 반전으로 세지 않는다")
    func microJitterDoesNotCountAsReversal() {
        let harness = PettingHarness()

        // 프레임마다 방향이 뒤집히는 1mm 왕복 (구간 길이 < 최소 구간 2cm)
        for i in 0..<60 {
            let sign: Float = i % 2 == 0 ? 1 : -1
            harness.frame(tangential: [sign * 0.001, 0, 0])
        }

        #expect(harness.state.reversalCount == 0)
        // 누적 6cm이지만 유효한 반전이 없어 미확정
        #expect(!harness.state.isPettingActive)
    }

    @Test("확정 후 쿨다운 동안은 다시 확정되지 않는다")
    func cooldownBlocksImmediateRedetection() {
        let harness = PettingHarness()

        var detections = harness.stroke(direction: [1, 0, 0], frames: 10)
        detections += harness.stroke(direction: [-1, 0, 0], frames: 10)
        detections += harness.stroke(direction: [1, 0, 0], frames: 10)
        #expect(detections.count == 1)

        // 곧바로 이어지는 왕복 2회 (쿨다운 0.5초 안쪽)
        var immediate = harness.stroke(direction: [1, 0, 0], frames: 6)
        immediate += harness.stroke(direction: [-1, 0, 0], frames: 6)
        immediate += harness.stroke(direction: [1, 0, 0], frames: 6)
        #expect(immediate.isEmpty)

        // 쿨다운이 지나면 다시 확정
        var later = harness.stroke(direction: [1, 0, 0], frames: 15)
        later += harness.stroke(direction: [-1, 0, 0], frames: 15)
        later += harness.stroke(direction: [1, 0, 0], frames: 15)
        #expect(later.count >= 1)
    }

    @Test("움직임이 끊기면 유예 시간 뒤 종료 판정이 된다")
    func endGraceAfterMovementStops() {
        let harness = PettingHarness()

        var detections = harness.stroke(direction: [1, 0, 0], frames: 10)
        detections += harness.stroke(direction: [-1, 0, 0], frames: 10)
        detections += harness.stroke(direction: [1, 0, 0], frames: 10)
        #expect(detections.count == 1)
        #expect(!harness.state.shouldEndPetting())

        // 0.7초 정지
        for _ in 0..<42 {
            harness.frame()
        }

        #expect(harness.state.shouldEndPetting())

        harness.state.markPettingEnded()
        #expect(!harness.state.isPettingActive)
    }

    @Test("스트로크 진행 중 판단은 접선 우세와 최근 움직임을 요구한다")
    func strokeLikelyInProgress() {
        let harness = PettingHarness()

        // 접선 3cm 누적 (반경 0)
        _ = harness.stroke(direction: [1, 0, 0], frames: 8)
        #expect(harness.state.isStrokeLikelyInProgress())

        // 0.2초 정지하면 더 이상 진행 중이 아니다
        for _ in 0..<12 {
            harness.frame()
        }
        #expect(!harness.state.isStrokeLikelyInProgress())
    }
}
