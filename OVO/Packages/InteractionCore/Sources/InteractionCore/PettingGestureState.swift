import Foundation
import simd

/// 한 손의 쓰다듬기 스트로크 상태.
///
/// evaluator가 매 프레임 손 이동을 접선/반경 성분으로 분해해서 넘겨주면,
/// 이 클래스는 접선 누적·반경 누적·방향 반전·지속 시간을 추적해
/// "쓰다듬기"로 확정할 수 있는지 판단한다.
///
/// 쓰다듬기 확정 조건 (모두 만족):
/// 1. 접선 누적 이동량이 기준 이상
/// 2. 첫 의미 있는 움직임부터 최소 지속 시간 경과
/// 3. 접선 누적이 반경 누적보다 우세 (찌르기 왕복 배제)
/// 4. 방향 반전 1회 이상 또는 단방향 큰 스트로크
public final class PettingGestureState {
    private let tuning: InteractionTuning
    private let now: () -> Date

    private(set) public var isPettingActive = false
    private(set) public var tangentialAccumulated: Float = 0
    private(set) public var radialAccumulated: Float = 0
    private(set) public var reversalCount = 0

    // 현재 스트로크 구간의 접선 진행 방향과 구간 누적 이동량.
    // 반전은 구간 이동량이 충분할 때만 인정한다 (손 떨림 배제)
    private var currentDirection: SIMD3<Float>?
    private var segmentAccumulated: Float = 0

    private var firstMeaningfulMovementAt: Date?
    private var lastMeaningfulMovementAt: Date?
    private var lastDetectedAt: Date?

    // 최근 접선 이동량 샘플 (스트로크 진행 중 판단용)
    private var recentTangentialSamples: [(time: Date, magnitude: Float)] = []

    public init(
        tuning: InteractionTuning = InteractionTuning(),
        now: @escaping () -> Date = { Date() }
    ) {
        self.tuning = tuning
        self.now = now
    }

    /// 스트로크 추적만 초기화 (감지 이력/활성 상태는 유지)
    public func reset() {
        tangentialAccumulated = 0
        radialAccumulated = 0
        reversalCount = 0
        currentDirection = nil
        segmentAccumulated = 0
        firstMeaningfulMovementAt = nil
    }

    /// 감지 이력까지 포함한 전체 초기화
    public func resetAll() {
        reset()
        lastMeaningfulMovementAt = nil
        lastDetectedAt = nil
        recentTangentialSamples.removeAll()
        isPettingActive = false
    }

    /// 매 프레임 분해된 이동 성분을 받아 쓰다듬기 확정 여부를 반환한다.
    /// - Parameters:
    ///   - tangentialMovement: 캐릭터 기준 접선 방향 이동 벡터
    ///   - radialDelta: 반경 방향 이동량 (부호 무관, 크기만 사용)
    /// - Returns: 쓰다듬기로 확정되면 intensity, 아니면 nil
    public func update(
        tangentialMovement: SIMD3<Float>,
        radialDelta: Float
    ) -> Float? {
        let tangentialMagnitude = simd_length(tangentialMovement)
        let radialMagnitude = abs(radialDelta)

        if radialMagnitude >= tuning.pettingMinimumFrameMovementDelta {
            radialAccumulated += radialMagnitude
        }

        if tangentialMagnitude >= tuning.pettingMinimumFrameMovementDelta {
            let timestamp = now()

            if firstMeaningfulMovementAt == nil {
                firstMeaningfulMovementAt = timestamp
            }
            lastMeaningfulMovementAt = timestamp

            recentTangentialSamples.append((timestamp, tangentialMagnitude))
            let cutoff = timestamp.addingTimeInterval(
                -tuning.strokingHoldRecentWindow * 2
            )
            recentTangentialSamples.removeAll { $0.time < cutoff }

            let direction = tangentialMovement / tangentialMagnitude

            if let currentDirection,
               simd_dot(currentDirection, direction) < tuning.pettingReversalDotThreshold {
                // 직전 구간이 충분히 길었을 때만 반전으로 인정
                if segmentAccumulated >= tuning.pettingMinimumStrokeSegment {
                    reversalCount += 1
                }
                segmentAccumulated = tangentialMagnitude
            } else {
                segmentAccumulated += tangentialMagnitude
            }

            currentDirection = direction
            tangentialAccumulated += tangentialMagnitude
        }

        return evaluateDetection()
    }

    private func evaluateDetection() -> Float? {
        guard let firstMovementAt = firstMeaningfulMovementAt else {
            return nil
        }

        guard now().timeIntervalSince(firstMovementAt)
                >= tuning.pettingMinimumDuration else {
            return nil
        }

        guard tangentialAccumulated >= tuning.pettingMinimumTangentialMovement else {
            return nil
        }

        // 찌르기(반경 왕복)는 접선 우세 조건에서 걸러진다
        guard tangentialAccumulated
                >= radialAccumulated * tuning.pettingTangentialDominanceRatio else {
            return nil
        }

        let isRoundTrip = reversalCount >= 1
        let isLongSingleStroke = tangentialAccumulated
            >= tuning.pettingSingleStrokeMinimumMovement

        guard isRoundTrip || isLongSingleStroke else {
            return nil
        }

        guard canDetectNow() else {
            return nil
        }

        let intensity = min(
            tangentialAccumulated / tuning.pettingIntensityReferenceMovement,
            1.0
        )

        lastDetectedAt = now()
        isPettingActive = true

        // 다음 감지를 위해 스트로크 누적만 초기화.
        // 연속 스트로크는 쿨다운이 지나면 다시 확정된다
        reset()
        firstMeaningfulMovementAt = now()

        return intensity
    }

    // MARK: - 상태 질의

    /// 쓰다듬기 감지 직후의 터치 억제
    public func shouldSuppressTouch() -> Bool {
        guard let lastDetectedAt else {
            return false
        }

        return now().timeIntervalSince(lastDetectedAt)
            < tuning.pettingTouchSuppressionDuration
    }

    /// 최근에 쓰다듬기성(접선) 움직임이 있었는지
    public func hasRecentPettingMovement() -> Bool {
        guard let lastMeaningfulMovementAt else {
            return false
        }

        return now().timeIntervalSince(lastMeaningfulMovementAt)
            < tuning.pettingRecentMovementDuration
    }

    /// 아직 쓰다듬기로 확정되지 않았지만 스트로크가 진행 중인 것으로 보이는지.
    /// 터치 확정을 잠시 보류하는 데 사용한다.
    /// 최근 창 안의 접선 이동이 충분하고(손 떨림 배제),
    /// 전체적으로 접선이 반경보다 우세해야 한다
    public func isStrokeLikelyInProgress() -> Bool {
        guard hasRecentPettingMovement() else {
            return false
        }

        let windowStart = now().addingTimeInterval(
            -tuning.strokingHoldRecentWindow
        )

        let recentTangential = recentTangentialSamples
            .filter { $0.time >= windowStart }
            .reduce(Float(0)) { $0 + $1.magnitude }

        guard recentTangential >= tuning.strokingHoldRecentTangential else {
            return false
        }

        return tangentialAccumulated >= radialAccumulated
    }

    /// 움직임이 끊긴 지 오래되어 쓰다듬기를 종료해야 하는지
    public func shouldEndPetting() -> Bool {
        guard isPettingActive,
              let lastMeaningfulMovementAt
        else {
            return false
        }

        return now().timeIntervalSince(lastMeaningfulMovementAt)
            >= tuning.pettingEndGraceDuration
    }

    public func markPettingEnded() {
        isPettingActive = false
        reset()
    }

    private func canDetectNow() -> Bool {
        guard let lastDetectedAt else {
            return true
        }

        return now().timeIntervalSince(lastDetectedAt)
            >= tuning.pettingEventCooldown
    }
}
