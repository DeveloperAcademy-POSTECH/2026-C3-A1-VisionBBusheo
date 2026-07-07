import Foundation
import Testing
import simd
@testable import InteractionCore

/// 프레임 단위로 evaluator를 구동하는 테스트 하네스 (60fps 가정).
/// 캐릭터 기준점은 원점, 표면 반경(contactRadius)은 5cm로 고정한다.
/// 따라서 중심 거리 기준으로:
/// - 터치 시작: < 0.06 (표면 margin 0.01)
/// - 터치 종료: > 0.085 (표면 margin 0.035)
/// - 쓰다듬기 추적: < 0.10 진입, > 0.12 이탈
private final class EvaluatorHarness {
    let clock = ManualClock()
    let evaluator: HandTouchEvaluator
    let target: SIMD3<Float> = .zero
    let contactRadius: Float = 0.05

    init(tuning: InteractionTuning = InteractionTuning()) {
        evaluator = HandTouchEvaluator(tuning: tuning, now: clock.now)
    }

    @discardableResult
    func frame(
        _ position: SIMD3<Float>,
        strokePositions: [SIMD3<Float>] = [],
        pokeSuppressed: Bool = false,
        disabled: Bool = false
    ) -> [HandTouchEvent] {
        clock.advance(by: 1.0 / 60.0)
        return evaluator.update(
            handPosition: position,
            targetPosition: target,
            contactRadius: contactRadius,
            strokePositions: strokePositions,
            isTouchDisabled: disabled,
            isPokeSuppressed: pokeSuppressed
        )
    }

    /// 같은 위치를 유지한 채 시간 경과
    @discardableResult
    func hold(
        _ position: SIMD3<Float>,
        for duration: TimeInterval,
        pokeSuppressed: Bool = false
    ) -> [HandTouchEvent] {
        var events: [HandTouchEvent] = []
        let frames = Int(duration * 60) + 1

        for _ in 0..<frames {
            events += frame(position, pokeSuppressed: pokeSuppressed)
        }

        return events
    }

    /// z축을 따라 직선 접근/후퇴.
    /// - stepPerFrame: 프레임당 이동량 (0.01 = 0.6m/s, 0.002 = 0.12m/s)
    @discardableResult
    func moveAlongZ(
        from start: Float,
        to end: Float,
        stepPerFrame: Float
    ) -> [HandTouchEvent] {
        var events: [HandTouchEvent] = []
        let step: Float = start < end ? stepPerFrame : -stepPerFrame
        var z = start

        while (step > 0 && z < end) || (step < 0 && z > end) {
            z += step
            z = step > 0 ? min(z, end) : max(z, end)
            events += frame([0, 0, z])
        }

        return events
    }

    /// 표면을 따라 원호를 그리는 스트로크 (반경 유지, 접선 이동만 발생).
    /// - radius: 중심 거리 (0.055 = 표면 살짝 안쪽)
    /// - angleStepPerFrame: 프레임당 각도. 접선 속도 = radius * step * 60
    /// - frames: 프레임 수. 양수 각도 → 한 방향
    @discardableResult
    func arcStroke(
        radius: Float,
        startAngle: Float,
        angleStepPerFrame: Float,
        frames: Int
    ) -> (events: [HandTouchEvent], endAngle: Float) {
        var events: [HandTouchEvent] = []
        var angle = startAngle

        for _ in 0..<frames {
            angle += angleStepPerFrame
            let position: SIMD3<Float> = [
                radius * sin(angle),
                0,
                radius * cos(angle)
            ]
            events += frame(position)
        }

        return (events, angle)
    }
}

private func touchBeganCount(_ events: [HandTouchEvent]) -> Int {
    events.filter { $0 == .touchBegan }.count
}

private func pettingCount(_ events: [HandTouchEvent]) -> Int {
    events.filter {
        if case .pettingDetected = $0 { return true }
        return false
    }.count
}

// MARK: - 터치 (표면 접촉)

@Suite("터치: 표면 접촉 판정")
struct TouchDetectionTests {

    @Test("빠른 접근(때리듯 만지기)은 표면에 닿는 즉시 터치가 된다")
    func fastPokeTriggersImmediateTouch() {
        let harness = EvaluatorHarness()

        // 0.6 m/s로 접근: 표면 margin(중심 0.06) 안으로 들어오는 프레임에 즉시 터치
        let events = harness.moveAlongZ(from: 0.20, to: 0.055, stepPerFrame: 0.01)

        #expect(touchBeganCount(events) == 1)
        #expect(pettingCount(events) == 0)
        #expect(harness.evaluator.isTouching)

        // 물러나면 터치 종료
        let retreat = harness.moveAlongZ(from: 0.055, to: 0.20, stepPerFrame: 0.01)
        #expect(retreat.contains(.touchEnded))
        #expect(pettingCount(retreat) == 0)
    }

    @Test("빠르게 넣었다 빼기를 반복해도 매번 터치이고 쓰다듬기로 오인되지 않는다")
    func repeatedFastJabsAreTouchesNotPetting() {
        let harness = EvaluatorHarness()
        var events: [HandTouchEvent] = []

        for _ in 0..<3 {
            events += harness.moveAlongZ(from: 0.20, to: 0.055, stepPerFrame: 0.01)
            events += harness.moveAlongZ(from: 0.055, to: 0.20, stepPerFrame: 0.01)
        }

        #expect(touchBeganCount(events) == 3)
        #expect(pettingCount(events) == 0)
    }

    @Test("느린 접촉은 짧은 확인 시간 뒤 터치가 된다")
    func slowContactBecomesTouchAfterConfirmDelay() {
        let harness = EvaluatorHarness()

        // 0.12 m/s로 천천히 접근 (즉시 터치 기준 0.25 미만)
        let approach = harness.moveAlongZ(from: 0.12, to: 0.058, stepPerFrame: 0.002)
        #expect(touchBeganCount(approach) == 0)

        // 표면에 손을 대고 잠시 유지하면 터치 확정
        let held = harness.hold([0, 0, 0.058], for: 0.2)
        #expect(touchBeganCount(held) == 1)
        #expect(pettingCount(held) == 0)
    }

    @Test("깊숙이 찌르지 않아도 표면 margin 안이면 터치가 된다")
    func surfaceContactIsEnoughForTouch() {
        let harness = EvaluatorHarness()

        // 표면(0.05)에서 5mm 위에 손을 올려두기만 해도 터치
        harness.moveAlongZ(from: 0.12, to: 0.059, stepPerFrame: 0.002)
        let held = harness.hold([0, 0, 0.059], for: 0.3)

        #expect(touchBeganCount(held) == 1)
    }

    @Test("반경 방향 왕복(찔렀다 빼기 반복)은 쓰다듬기로 오인되지 않는다")
    func radialJabbingIsNeverPetting() {
        let harness = EvaluatorHarness()
        var events: [HandTouchEvent] = []

        // 쓰다듬기 추적 범위 안에서 0.18 m/s로 앞뒤 왕복을 2초간 반복
        for _ in 0..<4 {
            events += harness.moveAlongZ(from: 0.10, to: 0.055, stepPerFrame: 0.003)
            events += harness.moveAlongZ(from: 0.055, to: 0.10, stepPerFrame: 0.003)
        }

        #expect(pettingCount(events) == 0)
    }
}

// MARK: - 쓰다듬기

@Suite("쓰다듬기: 접선 스트로크 판정")
struct PettingDetectionTests {

    @Test("표면을 따라 왕복 스트로크하면 터치가 아니라 쓰다듬기가 된다")
    func surfaceStrokeBecomesPettingNotTouch() {
        let harness = EvaluatorHarness()

        // 표면 바로 위에서 좌우 왕복 2회 (접선 속도 ~0.2m/s, 편도 6.6cm)
        let sweep1 = harness.arcStroke(
            radius: 0.055,
            startAngle: 0,
            angleStepPerFrame: 0.06,
            frames: 20
        )
        let sweep2 = harness.arcStroke(
            radius: 0.055,
            startAngle: sweep1.endAngle,
            angleStepPerFrame: -0.06,
            frames: 20
        )
        let sweep3 = harness.arcStroke(
            radius: 0.055,
            startAngle: sweep2.endAngle,
            angleStepPerFrame: 0.06,
            frames: 20
        )

        let events = sweep1.events + sweep2.events + sweep3.events
        #expect(pettingCount(events) >= 1)
        #expect(touchBeganCount(events) == 0)
    }

    @Test("긴 단방향 스트로크는 쓰다듬기로 인정되지 않는다")
    func longSingleStrokeIsNotPetting() {
        let harness = EvaluatorHarness()

        // 편도 약 13cm (0.055 * 0.04 * 60프레임)
        let sweep = harness.arcStroke(
            radius: 0.055,
            startAngle: -1.2,
            angleStepPerFrame: 0.04,
            frames: 60
        )

        #expect(pettingCount(sweep.events) == 0)
    }

    @Test("짧은 왕복(누적 부족)은 쓰다듬기가 되지 않는다")
    func tinyWiggleIsNotPetting() {
        let harness = EvaluatorHarness()

        // 편도 1.1cm 왕복 (누적 4.4cm < 기준 5cm이 되도록 두 번만)
        var events: [HandTouchEvent] = []
        var angle: Float = 0

        for _ in 0..<2 {
            let forward = harness.arcStroke(
                radius: 0.055,
                startAngle: angle,
                angleStepPerFrame: 0.04,
                frames: 5
            )
            angle = forward.endAngle
            events += forward.events

            let backward = harness.arcStroke(
                radius: 0.055,
                startAngle: angle,
                angleStepPerFrame: -0.04,
                frames: 5
            )
            angle = backward.endAngle
            events += backward.events
        }

        #expect(pettingCount(events) == 0)
    }

    @Test("빠르게 스치고 지나가는 손(짧은 체류)은 쓰다듬기가 되지 않는다")
    func quickBrushThroughIsNotPetting() {
        let harness = EvaluatorHarness()

        // 0.55 m/s로 표면을 스치고 지나감: 접선 이동은 크지만 체류 0.2초 미만
        let sweep = harness.arcStroke(
            radius: 0.055,
            startAngle: -0.8,
            angleStepPerFrame: 0.1,
            frames: 11
        )

        // 마지막 위치에서 반경 방향으로 빠르게 이탈
        var exit: [HandTouchEvent] = []
        let endDirection: SIMD3<Float> = [sin(sweep.endAngle), 0, cos(sweep.endAngle)]

        for i in 1...15 {
            let radius = 0.055 + Float(i) * 0.01
            exit += harness.frame(endDirection * radius)
        }

        #expect(pettingCount(sweep.events + exit) == 0)
    }

    @Test("손바닥 추적 포인트만 가까워도 쓰다듬기가 인식된다")
    func palmStrokePositionsDrivePetting() {
        let harness = EvaluatorHarness()

        // 검지 끝은 멀리(0.15), 손바닥 포인트가 표면을 따라 왕복
        var events: [HandTouchEvent] = []
        var angle: Float = 0
        let step: Float = 0.06

        for i in 0..<60 {
            let direction: Float = i < 20 ? step : (i < 40 ? -step : step)
            angle += direction
            let palm: SIMD3<Float> = [
                0.055 * sin(angle),
                0,
                0.055 * cos(angle)
            ]
            events += harness.frame(
                [0, 0, 0.15],
                strokePositions: [[0, 0, 0.15], palm]
            )
        }

        #expect(pettingCount(events) >= 1)
        #expect(touchBeganCount(events) == 0)
    }
}

// MARK: - 배타 규칙

@Suite("배타: 쓰다듬기/터치 상호 차단")
struct ExclusionTests {

    /// 쓰다듬기를 확정시킨 harness를 반환
    private func makePettingHarness() -> EvaluatorHarness {
        let harness = EvaluatorHarness()

        let sweep1 = harness.arcStroke(
            radius: 0.055,
            startAngle: 0,
            angleStepPerFrame: 0.06,
            frames: 20
        )
        let sweep2 = harness.arcStroke(
            radius: 0.055,
            startAngle: sweep1.endAngle,
            angleStepPerFrame: -0.06,
            frames: 20
        )
        let sweep3 = harness.arcStroke(
            radius: 0.055,
            startAngle: sweep2.endAngle,
            angleStepPerFrame: 0.06,
            frames: 20
        )

        precondition(pettingCount(sweep1.events + sweep2.events + sweep3.events) >= 1)
        return harness
    }

    @Test("쓰다듬기 진행 중에는 터치가 시작되지 않는다")
    func activePettingBlocksTouch() {
        let harness = makePettingHarness()

        // 쓰다듬기 확정 후 표면 안쪽에 손을 유지해도 터치는 시작되지 않는다
        let held = harness.hold([0, 0, 0.055], for: 1.0)
        #expect(touchBeganCount(held) == 0)
    }

    @Test("쓰다듬기 종료 후에도 존을 벗어나지 않은 손은 터치가 되지 않는다")
    func reentryRequiredAfterPetting() {
        let harness = makePettingHarness()

        // 움직임을 멈추고 오래 유지: 쓰다듬기 종료 + 억제 해제 이후에도
        // 존 안에 머문 손은 터치로 인정되지 않는다
        let held = harness.hold([0, 0, 0.055], for: 2.5)
        #expect(held.contains(.pettingEnded))
        #expect(touchBeganCount(held) == 0)

        // 존 밖으로 나갔다가 빠르게 다시 들어오면 터치
        harness.moveAlongZ(from: 0.055, to: 0.20, stepPerFrame: 0.01)
        let reentry = harness.moveAlongZ(from: 0.20, to: 0.055, stepPerFrame: 0.01)
        #expect(touchBeganCount(reentry) == 1)
    }

    @Test("컨트롤러가 poke를 억제하는 동안에는 빠른 접근도 터치가 되지 않는다")
    func pokeSuppressionBlocksFastTouch() {
        let harness = EvaluatorHarness()
        var events: [HandTouchEvent] = []

        var z: Float = 0.20
        while z > 0.055 {
            z -= 0.01
            events += harness.frame([0, 0, max(z, 0.055)], pokeSuppressed: true)
        }
        events += harness.hold([0, 0, 0.055], for: 0.5, pokeSuppressed: true)

        #expect(touchBeganCount(events) == 0)

        // 억제가 풀려도 존 안에 머문 손은 재진입 전까지 터치 불가
        let stillHeld = harness.hold([0, 0, 0.055], for: 0.5)
        #expect(touchBeganCount(stillHeld) == 0)
    }

    @Test("터치 비활성화 시 진행 중인 터치가 종료된다")
    func disablingEndsActiveTouch() {
        let harness = EvaluatorHarness()

        harness.moveAlongZ(from: 0.20, to: 0.055, stepPerFrame: 0.01)
        #expect(harness.evaluator.isTouching)

        let events = harness.frame([0, 0, 0.055], disabled: true)
        #expect(events.contains(.touchEnded))
        #expect(!harness.evaluator.isTouching)
    }
}
