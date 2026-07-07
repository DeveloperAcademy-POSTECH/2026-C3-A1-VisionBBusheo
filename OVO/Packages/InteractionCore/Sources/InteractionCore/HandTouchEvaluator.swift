import Foundation
import simd

/// 한 손에 대한 프레임 단위 판정 결과.
/// 손 구분(HandSide)은 호출 측(앱)이 붙인다.
public enum HandTouchEvent: Equatable, Sendable {
    case touchBegan
    case touchEnded
    case pettingDetected(intensity: Float)
    case pettingEnded
}

/// 한 손의 터치/쓰다듬기 상태 머신.
/// 매 프레임 손 위치·캐릭터 기준점·캐릭터 표면 반경을 받아 이벤트를 반환한다.
/// RealityKit에 의존하지 않으므로 macOS 유닛 테스트가 가능하다.
///
/// 판정의 의미적 분리:
/// - 터치(touch)는 검지 끝이 캐릭터 **표면**에 닿는 것이다.
///   `contactRadius`(캐릭터 중심→표면 거리)를 기준으로 표면 거리로 판정하므로
///   중심 깊숙이 찌를 필요가 없다. 빠르게 접근하면(반경 속도 우세) 즉시 터치,
///   느리게 접촉하면 짧은 확인 시간 뒤 터치.
/// - 쓰다듬기(petting)는 표면 근처에서 **접선 방향으로 지속되는** 이동이다.
///   접선 누적·최소 지속시간·접선/반경 우세를 모두 요구하므로
///   찌르기 왕복이나 빠르게 스치는 접촉은 쓰다듬기로 오인되지 않는다.
public final class HandTouchEvaluator {
    private let tuning: InteractionTuning
    private let now: () -> Date
    private let pettingState: PettingGestureState

    public private(set) var isTouching = false
    public private(set) var isInPettingRange = false

    // 터치 존(표면 margin 안)에 들어온 시각. 확인 지연/보류 시간 계산 기준
    private var touchZoneEnteredAt: Date?

    // 쓰다듬기 종료(또는 외부 억제) 시점에 이미 터치 존 안에 있던 손은
    // 한 번 존 밖으로 나갔다가 다시 들어와야 터치로 인정한다.
    private var requiresExitBeforeTouch = false

    // 쓰다듬기 이동 분해 기준이 되는 직전 프레임 스트로크 중심
    private var lastStrokeCentroid: SIMD3<Float>?

    // 반경/접선 속도 추정용 최근 검지 끝 샘플
    private struct HandSample {
        let time: Date
        let position: SIMD3<Float>
        let distanceToTarget: Float
    }

    private var recentSamples: [HandSample] = []

    public init(
        tuning: InteractionTuning = InteractionTuning(),
        now: @escaping () -> Date = { Date() }
    ) {
        self.tuning = tuning
        self.now = now
        self.pettingState = PettingGestureState(tuning: tuning, now: now)
    }

    /// - Parameters:
    ///   - handPosition: 찌르기 판정 포인트(검지 끝)의 월드 좌표
    ///   - targetPosition: 캐릭터 판정 기준점(중심)의 월드 좌표
    ///   - contactRadius: 기준점에서 캐릭터 표면까지의 거리.
    ///     호출 측이 visualBounds에서 손 방향으로 계산해서 넘긴다
    ///   - strokePositions: 쓰다듬기 추적 포인트들(검지/중지/손바닥 등).
    ///     비어 있으면 `handPosition` 하나로 판정한다
    ///   - isTouchDisabled: 손바닥 제스처 등으로 이 손의 상호작용 전체를 막아야 할 때 true
    ///   - isPokeSuppressed: 쓰다듬기 진행/복귀 중이라 터치(찌르기)만 막아야 할 때 true
    public func update(
        handPosition: SIMD3<Float>,
        targetPosition: SIMD3<Float>,
        contactRadius: Float,
        strokePositions: [SIMD3<Float>] = [],
        isTouchDisabled: Bool = false,
        isPokeSuppressed: Bool = false
    ) -> [HandTouchEvent] {
        var events: [HandTouchEvent] = []

        if isTouchDisabled {
            if isTouching {
                isTouching = false
                events.append(.touchEnded)
            }

            isInPettingRange = false
            touchZoneEnteredAt = nil
            requiresExitBeforeTouch = false
            lastStrokeCentroid = nil
            recentSamples.removeAll()
            pettingState.reset()
            return events
        }

        let strokePoints = strokePositions.isEmpty ? [handPosition] : strokePositions
        let strokeCentroid = strokePoints.reduce(SIMD3<Float>.zero, +)
            / Float(strokePoints.count)

        // 표면 거리: 중심 거리에서 표면 반경을 뺀 값
        let indexDistance = simd_distance(handPosition, targetPosition)
        let indexSurfaceDistance = indexDistance - contactRadius

        // 쓰다듬기 범위 판정: 추적 포인트 중 가장 가까운 것 기준
        let strokeSurfaceDistance = strokePoints
            .map { simd_distance($0, targetPosition) - contactRadius }
            .min() ?? .greatestFiniteMagnitude

        recordSample(position: handPosition, distanceToTarget: indexDistance)

        // 1. 쓰다듬기 추적 범위 진입
        if !isInPettingRange
            && strokeSurfaceDistance < tuning.pettingStartSurfaceMargin {
            isInPettingRange = true
            lastStrokeCentroid = strokeCentroid
            pettingState.reset()
        }

        // 2. 쓰다듬기 추적 범위 이탈
        if isInPettingRange
            && strokeSurfaceDistance > tuning.pettingEndSurfaceMargin {
            isInPettingRange = false
            touchZoneEnteredAt = nil
            lastStrokeCentroid = nil

            if pettingState.isPettingActive {
                pettingState.markPettingEnded()
                events.append(.pettingEnded)
            } else {
                pettingState.reset()
            }
        }

        // 3. 쓰다듬기 감지: 터치보다 먼저 검사.
        //    스트로크 중심 이동을 접선/반경 성분으로 분해해서 공급한다
        if isInPettingRange {
            let (tangential, radialDelta) = decomposeStrokeMovement(
                strokeCentroid: strokeCentroid,
                targetPosition: targetPosition
            )

            if let intensity = pettingState.update(
                tangentialMovement: tangential,
                radialDelta: radialDelta
            ) {
                // 쓰다듬기가 잡히면 터치 후보는 취소
                touchZoneEnteredAt = nil

                if isTouching {
                    isTouching = false
                    events.append(.touchEnded)
                }

                events.append(.pettingDetected(intensity: intensity))
                return events
            }

            if pettingState.shouldEndPetting() {
                pettingState.markPettingEnded()
                events.append(.pettingEnded)
            }
        }

        // 4. 쓰다듬기 진행 중이거나 직후이면 터치로 넘기지 않음
        //    - isPettingActive: 쓰다듬기가 아직 종료되지 않음
        //    - shouldSuppressTouch: 마지막 감지 후 억제 시간 이내
        //    - isPokeSuppressed: 컨트롤러가 쓰다듬기 반응/복귀 중
        let isPettingSuppressed = pettingState.shouldSuppressTouch()
            || pettingState.isPettingActive

        if isPettingSuppressed || isPokeSuppressed {
            touchZoneEnteredAt = nil

            // 억제가 풀린 뒤에도 존 안에 머물러 있던 손이
            // 곧바로 터치로 인정되지 않도록 재진입을 요구한다
            if indexSurfaceDistance < tuning.touchStartSurfaceMargin {
                requiresExitBeforeTouch = true
            }

            if isTouching {
                isTouching = false
                events.append(.touchEnded)
            }

            return events
        }

        // 5. 재진입 요구: 존 밖으로 나가야 해제
        if requiresExitBeforeTouch {
            if indexSurfaceDistance > tuning.touchEndSurfaceMargin {
                requiresExitBeforeTouch = false
            } else {
                touchZoneEnteredAt = nil
                return events
            }
        }

        // 6. 터치 판정: 검지 끝이 표면 margin 안
        if !isTouching
            && indexSurfaceDistance < tuning.touchStartSurfaceMargin {

            let zoneEnteredAt: Date

            if let existing = touchZoneEnteredAt {
                zoneEnteredAt = existing
            } else {
                zoneEnteredAt = now()
                touchZoneEnteredAt = zoneEnteredAt
            }

            // 6-1. 빠른 접근(반경 속도 우세)은 즉시 터치.
            //      때리듯 빠르게 만지는 손이 쓰다듬기 관찰을 기다리지 않게 한다
            let (radialInwardSpeed, tangentialSpeed) = estimateApproachSpeed(
                targetPosition: targetPosition
            )

            if radialInwardSpeed >= tuning.fastPokeRadialSpeed
                && radialInwardSpeed >= tangentialSpeed {
                isTouching = true
                touchZoneEnteredAt = nil
                events.append(.touchBegan)
                return events
            }

            let elapsedInZone = now().timeIntervalSince(zoneEnteredAt)

            // 6-2. 스트로크가 진행 중인 것으로 보이면 잠시 보류 (쓰다듬기에게 기회).
            //      보류 한도를 넘기면 터치로 확정한다
            if pettingState.isStrokeLikelyInProgress()
                && elapsedInZone < tuning.touchHoldWhileStrokingMax {
                return events
            }

            // 6-3. 느린 접촉은 짧은 확인 시간 뒤 터치
            guard elapsedInZone >= tuning.touchConfirmDelay else {
                return events
            }

            isTouching = true
            touchZoneEnteredAt = nil
            events.append(.touchBegan)
            return events
        }

        // 7. 터치 종료: 표면에서 멀어짐
        if isTouching
            && indexSurfaceDistance > tuning.touchEndSurfaceMargin {
            isTouching = false
            touchZoneEnteredAt = nil
            events.append(.touchEnded)
        }

        if !isTouching
            && indexSurfaceDistance > tuning.touchEndSurfaceMargin {
            touchZoneEnteredAt = nil
        }

        return events
    }

    // MARK: - 이동 분해

    /// 스트로크 중심의 프레임 이동을 접선 벡터와 반경 성분으로 분해한다
    private func decomposeStrokeMovement(
        strokeCentroid: SIMD3<Float>,
        targetPosition: SIMD3<Float>
    ) -> (tangential: SIMD3<Float>, radialDelta: Float) {
        guard let lastCentroid = lastStrokeCentroid else {
            lastStrokeCentroid = strokeCentroid
            return (.zero, 0)
        }

        let movement = strokeCentroid - lastCentroid
        lastStrokeCentroid = strokeCentroid

        let radialVector = targetPosition - strokeCentroid
        let radialLength = simd_length(radialVector)

        guard radialLength > 0.000001 else {
            return (movement, 0)
        }

        let radialDirection = radialVector / radialLength
        let radialDelta = simd_dot(movement, radialDirection)
        let tangential = movement - radialDirection * radialDelta

        return (tangential, radialDelta)
    }

    // MARK: - 속도 추정

    private func recordSample(
        position: SIMD3<Float>,
        distanceToTarget: Float
    ) {
        let timestamp = now()

        recentSamples.append(
            HandSample(
                time: timestamp,
                position: position,
                distanceToTarget: distanceToTarget
            )
        )

        // 속도 창의 2배보다 오래된 샘플은 버린다
        let cutoff = timestamp.addingTimeInterval(-tuning.velocityWindow * 2)
        recentSamples.removeAll { $0.time < cutoff }
    }

    /// 최근 샘플 창에서 반경 접근 속도(캐릭터를 향해 +)와 접선 속도를 추정한다
    private func estimateApproachSpeed(
        targetPosition: SIMD3<Float>
    ) -> (radialInward: Float, tangential: Float) {
        guard let newest = recentSamples.last else {
            return (0, 0)
        }

        let windowStart = newest.time.addingTimeInterval(-tuning.velocityWindow)

        // 창 안에서 가장 오래된 샘플
        guard let oldest = recentSamples.first(where: { $0.time >= windowStart })
        else {
            return (0, 0)
        }

        let interval = Float(newest.time.timeIntervalSince(oldest.time))

        guard interval >= Float(tuning.velocityMinimumSampleGap) else {
            return (0, 0)
        }

        let radialInward = (oldest.distanceToTarget - newest.distanceToTarget)
            / interval

        let displacement = newest.position - oldest.position
        let radialVector = targetPosition - newest.position
        let radialLength = simd_length(radialVector)

        guard radialLength > 0.000001 else {
            return (radialInward, 0)
        }

        let radialDirection = radialVector / radialLength
        let radialComponent = radialDirection
            * simd_dot(displacement, radialDirection)
        let tangentialSpeed = simd_length(displacement - radialComponent)
            / interval

        return (radialInward, tangentialSpeed)
    }
}
