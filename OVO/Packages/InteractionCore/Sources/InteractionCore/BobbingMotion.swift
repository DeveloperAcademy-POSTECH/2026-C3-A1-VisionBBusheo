import Foundation

/// 위상 연속 사인 기반의 bobbing(둥실거림) 모델.
///
/// RealityKit 애니메이션 대신 매 프레임 y 오프셋을 직접 계산한다.
/// 진폭이 목표값으로 부드럽게(지수 평활) 수렴하고 위상은 끊기지 않으므로,
/// 손 접근 등으로 진폭 목표가 바뀌어도 움직임이 뚝 끊기지 않는다.
public struct BobbingMotion: Sendable {

    /// 현재 위상 (라디안). y = amplitude * sin(phase)
    public private(set) var phase: Double = 0

    /// 현재 진폭 (m). 목표 진폭으로 지수적으로 수렴한다
    public private(set) var amplitude: Float

    public init(initialAmplitude: Float) {
        self.amplitude = initialAmplitude
    }

    /// 현재 y 오프셋에 위상을 맞춰 재개한다.
    /// 정지/인터럽트 후 다시 시작할 때 현재 위치에서 자연스럽게 이어지게 한다
    public mutating func resume(matchingOffset y: Float) {
        guard amplitude > 0.0001 else {
            phase = 0
            return
        }

        let ratio = max(-1, min(1, Double(y / amplitude)))
        phase = asin(ratio)
    }

    /// 한 프레임 진행하고 y 오프셋을 반환한다.
    /// - Parameters:
    ///   - deltaTime: 프레임 시간
    ///   - targetAmplitude: 목표 진폭 (m)
    ///   - halfPeriod: 최저점→최고점까지 걸리는 시간 (기존 bobbingDuration과 동일한 의미)
    ///   - smoothingTimeConstant: 진폭 수렴 시상수. 작을수록 빨리 수렴
    public mutating func advance(
        deltaTime: TimeInterval,
        targetAmplitude: Float,
        halfPeriod: TimeInterval,
        smoothingTimeConstant: TimeInterval
    ) -> Float {
        guard deltaTime > 0 else {
            return amplitude * Float(sin(phase))
        }

        if smoothingTimeConstant > 0 {
            let blend = Float(1 - exp(-deltaTime / smoothingTimeConstant))
            amplitude += (targetAmplitude - amplitude) * blend
        } else {
            amplitude = targetAmplitude
        }

        if halfPeriod > 0 {
            phase += .pi * deltaTime / halfPeriod

            if phase > 2 * .pi {
                phase -= 2 * .pi
            }
        }

        return amplitude * Float(sin(phase))
    }
}
