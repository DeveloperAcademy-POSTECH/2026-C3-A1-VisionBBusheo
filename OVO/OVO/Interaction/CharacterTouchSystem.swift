// 캐릭터 접촉 감지
// 판정 로직은 InteractionCore.HandTouchEvaluator에 있고,
// 이 클래스는 RealityKit 씬과 evaluator를 연결한다.
//
// 터치/쓰다듬기 판정은 캐릭터 "표면" 기준이다.
// 매 프레임 캐릭터 visualBounds에서 손 방향의 표면 반경(타원체 근사)을 계산해
// evaluator에 넘긴다.

import InteractionCore
import RealityKit
import SwiftUI
import simd

final class CharacterTouchSystem {

    private var hasPrintedBoundsInfo = false

    // 접촉 감지 시작 및 EventSubscription 반환
    func start(
        content: RealityViewContent,
        character: Entity,
        handMarkers: HandMarkers,
        debugMarker: ModelEntity?,
        isTouchDisabled: @escaping (HandSide) -> Bool = { _ in false },
        isPokeSuppressed: @escaping () -> Bool = { false },
        onHandProximity: @escaping (Float) -> Void = { _ in },
        onEvent: @escaping (CharacterInteractionEvent) -> Void
    ) -> EventSubscription {

        let leftEvaluator = HandTouchEvaluator(tuning: SceneConfig.interactionTuning)
        let rightEvaluator = HandTouchEvaluator(tuning: SceneConfig.interactionTuning)

        // 매 프레임 실행되는 업데이트 루프 반환
        return content.subscribe(to: SceneEvents.Update.self) { _ in
            let bounds = character.visualBounds(relativeTo: nil)
            let targetPosition = self.characterTargetPosition(bounds: bounds)

            debugMarker?.setPosition(targetPosition, relativeTo: nil)

            self.updateHand(
                handMarker: handMarkers.left,
                evaluator: leftEvaluator,
                targetPosition: targetPosition,
                bounds: bounds,
                isTouchDisabled: isTouchDisabled(handMarkers.left.side),
                isPokeSuppressed: isPokeSuppressed(),
                onEvent: onEvent
            )

            self.updateHand(
                handMarker: handMarkers.right,
                evaluator: rightEvaluator,
                targetPosition: targetPosition,
                bounds: bounds,
                isTouchDisabled: isTouchDisabled(handMarkers.right.side),
                isPokeSuppressed: isPokeSuppressed(),
                onEvent: onEvent
            )

            // 손-표면 최소 거리 (bobbing 진폭 감쇠 등에 사용)
            let proximity = self.minimumHandSurfaceDistance(
                handMarkers: handMarkers,
                targetPosition: targetPosition,
                bounds: bounds
            )
            onHandProximity(proximity)

            // 접촉 이벤트 발생 시 캐릭터 디버그 마커 색상 변경
            let isAnyHandTouching =
                leftEvaluator.isTouching || rightEvaluator.isTouching

            debugMarker?.setColor(isAnyHandTouching ? .yellow : .red)
        }
    }

    private func updateHand(
        handMarker: HandMarker,
        evaluator: HandTouchEvaluator,
        targetPosition: SIMD3<Float>,
        bounds: BoundingBox,
        isTouchDisabled: Bool,
        isPokeSuppressed: Bool,
        onEvent: @escaping (CharacterInteractionEvent) -> Void
    ) {
        let handPosition = handMarker.marker.position(relativeTo: nil)

        let contactRadius = Self.surfaceRadius(
            from: targetPosition,
            toward: handPosition,
            extents: bounds.extents
        )

        let events = evaluator.update(
            handPosition: handPosition,
            targetPosition: targetPosition,
            contactRadius: contactRadius,
            strokePositions: handMarker.strokePositions,
            isTouchDisabled: isTouchDisabled,
            isPokeSuppressed: isPokeSuppressed
        )

        for event in events {
            switch event {
            case .touchBegan:
                print("\(handMarker.displayName) 캐릭터 접촉 시작")
                handMarker.marker.setColor(.yellow)
                onEvent(.touchBegan(hand: handMarker.side))

            case .touchEnded:
                print("\(handMarker.displayName) 캐릭터 접촉 종료")
                handMarker.marker.setColor(handMarker.defaultColor)
                onEvent(.touchEnded(hand: handMarker.side))

            case .pettingDetected(let intensity):
                print("\(handMarker.displayName) 쓰다듬기 감지 intensity:", intensity)
                onEvent(
                    .pettingDetected(
                        hand: handMarker.side,
                        intensity: intensity
                    )
                )

            case .pettingEnded:
                print("\(handMarker.displayName) 쓰다듬기 종료")
                onEvent(.pettingEnded(hand: handMarker.side))
            }
        }
    }

    // 양손 추적 포인트와 캐릭터 표면 사이의 최소 거리.
    // 추적되는 손이 없으면 매우 큰 값을 반환한다
    private func minimumHandSurfaceDistance(
        handMarkers: HandMarkers,
        targetPosition: SIMD3<Float>,
        bounds: BoundingBox
    ) -> Float {
        let points = handMarkers.left.strokePositions
            + handMarkers.right.strokePositions

        let distances = points.map { point in
            simd_distance(point, targetPosition) - Self.surfaceRadius(
                from: targetPosition,
                toward: point,
                extents: bounds.extents
            )
        }

        return distances.min() ?? .greatestFiniteMagnitude
    }

    // 기준점에서 특정 방향으로의 캐릭터 표면 반경 (visualBounds 타원체 근사)
    static func surfaceRadius(
        from targetPosition: SIMD3<Float>,
        toward point: SIMD3<Float>,
        extents: SIMD3<Float>
    ) -> Float {
        let semiAxes = simd_max(
            extents * 0.5,
            SIMD3<Float>(repeating: 0.0001)
        )

        let offset = point - targetPosition
        let length = simd_length(offset)

        guard length > 0.000001 else {
            return simd_reduce_min(semiAxes)
        }

        let direction = offset / length
        let scaled = direction / semiAxes
        let quadratic = simd_length(scaled)

        guard quadratic > 0.000001 else {
            return simd_reduce_min(semiAxes)
        }

        return 1 / quadratic
    }

    // 캐릭터 위치 구하기
    // 시각적 중심점에 맞추어 Entity의 좌표값 반환
    private func characterTargetPosition(bounds: BoundingBox) -> SIMD3<Float> {
        if SceneConfig.shouldPrintBoundsInfo && !hasPrintedBoundsInfo {
            hasPrintedBoundsInfo = true
            print("캐릭터 bounds center:", bounds.center)
            print("캐릭터 bounds extents:", bounds.extents)
        }

        return SIMD3<Float>(
            bounds.center.x,
            bounds.center.y + bounds.extents.y * SceneConfig.targetHeightOffsetRatio,
            bounds.center.z
        )
    }
}
