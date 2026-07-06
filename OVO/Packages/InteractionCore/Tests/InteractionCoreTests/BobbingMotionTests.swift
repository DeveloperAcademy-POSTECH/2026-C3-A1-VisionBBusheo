import Foundation
import Testing
@testable import InteractionCore

@Suite("BobbingMotion: 위상 연속 사인 구동")
struct BobbingMotionTests {

    private let frameTime: TimeInterval = 1.0 / 60.0
    private let halfPeriod: TimeInterval = 1.2
    private let tau: TimeInterval = 0.35

    @Test("진폭이 목표값으로 수렴하고 출력이 진폭 범위를 넘지 않는다")
    func amplitudeConvergesToTarget() {
        var motion = BobbingMotion(initialAmplitude: 0.04)

        // 2초간 목표 진폭 0.01로 구동
        for _ in 0..<120 {
            let y = motion.advance(
                deltaTime: frameTime,
                targetAmplitude: 0.01,
                halfPeriod: halfPeriod,
                smoothingTimeConstant: tau
            )
            #expect(abs(y) <= 0.04 + 0.0001)
        }

        #expect(abs(motion.amplitude - 0.01) < 0.001)

        // 이후 출력은 ±1cm 안에 머문다
        for _ in 0..<120 {
            let y = motion.advance(
                deltaTime: frameTime,
                targetAmplitude: 0.01,
                halfPeriod: halfPeriod,
                smoothingTimeConstant: tau
            )
            #expect(abs(y) <= 0.011)
        }
    }

    @Test("진폭 목표가 바뀌어도 프레임 간 y 변화량이 작다 (뚝 끊김 없음)")
    func outputIsContinuousAcrossAmplitudeChange() {
        var motion = BobbingMotion(initialAmplitude: 0.04)
        var previous = motion.advance(
            deltaTime: frameTime,
            targetAmplitude: 0.04,
            halfPeriod: halfPeriod,
            smoothingTimeConstant: tau
        )

        // 1초 정상 구동 후 목표를 0.01로 급변, 다시 1초 뒤 0.04로 복귀
        for i in 1..<240 {
            let target: Float = (i < 60 || i >= 120) ? 0.04 : 0.01
            let y = motion.advance(
                deltaTime: frameTime,
                targetAmplitude: target,
                halfPeriod: halfPeriod,
                smoothingTimeConstant: tau
            )

            // 한 프레임 y 변화량 상한:
            // 위상 진행(≤ A·π/halfPeriod·dt ≈ 1.8mm) + 진폭 수렴(≤ ΔA·dt/τ ≈ 1.5mm)
            #expect(abs(y - previous) < 0.004)
            previous = y
        }
    }

    @Test("resume은 현재 y 오프셋에 위상을 맞춘다")
    func resumeMatchesCurrentOffset() {
        var motion = BobbingMotion(initialAmplitude: 0.04)
        motion.resume(matchingOffset: 0.02)

        let y = motion.advance(
            deltaTime: 0.001,
            targetAmplitude: 0.04,
            halfPeriod: halfPeriod,
            smoothingTimeConstant: tau
        )

        // 아주 작은 시간 진행 후에도 0.02 근처에서 이어진다
        #expect(abs(y - 0.02) < 0.001)
    }

    @Test("진폭 범위를 벗어난 오프셋에서 resume해도 안전하다")
    func resumeClampsOutOfRangeOffset() {
        var motion = BobbingMotion(initialAmplitude: 0.04)
        motion.resume(matchingOffset: 0.1)

        let y = motion.advance(
            deltaTime: frameTime,
            targetAmplitude: 0.04,
            halfPeriod: halfPeriod,
            smoothingTimeConstant: tau
        )

        #expect(y.isFinite)
        #expect(abs(y) <= 0.04 + 0.0001)
    }
}
