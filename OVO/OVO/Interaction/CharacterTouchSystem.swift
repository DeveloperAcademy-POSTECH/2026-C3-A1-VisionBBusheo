// 캐릭터 접촉 감지

import RealityKit
import SwiftUI
import simd

final class CharacterTouchSystem {

    // 접촉 감지 시작 및 EventSubscription 반환
    func start(
        content: RealityViewContent,
        character: Entity,
        handMarkers: HandMarkers,
        debugMarker: ModelEntity?,
        isTouchDisabled: @escaping (HandSide) -> Bool = { _ in false },
        onEvent: @escaping (CharacterInteractionEvent) -> Void
    ) -> EventSubscription {

        // 접촉 상태 저장용 객체 생성
        let touchState = TouchState()

        // 매 프레임 실행되는 업데이트 루프 반환
        return content.subscribe(to: SceneEvents.Update.self) { _ in
            let targetPosition = self.characterTargetPosition(
                character: character,
                touchState: touchState
            )

            debugMarker?.setPosition(targetPosition, relativeTo: nil)

            // 왼손의 상태 업데이트
            self.updateHandTouch(
                handMarker: handMarkers.left,
                targetPosition: targetPosition,
                isTouching: &touchState.isLeftTouching,
                isTouchDisabled: isTouchDisabled(handMarkers.left.side),
                onEvent: onEvent
            )

            // 오른손의 상태 업데이트
            self.updateHandTouch(
                handMarker: handMarkers.right,
                targetPosition: targetPosition,
                isTouching: &touchState.isRightTouching,
                isTouchDisabled: isTouchDisabled(handMarkers.right.side),
                onEvent: onEvent
            )

            // 접촉 이벤트 발생 시 true
            let isAnyHandTouching =
                touchState.isLeftTouching ||
                touchState.isRightTouching

            // 접촉 이벤트 발생 시 캐릭터 디버그 마커 색상 변경
            debugMarker?.setColor(isAnyHandTouching ? .yellow : .red)
        }
    }

    private func updateHandTouch(
        handMarker: HandMarker,
        targetPosition: SIMD3<Float>,
        isTouching: inout Bool,
        isTouchDisabled: Bool,
        onEvent: @escaping (CharacterInteractionEvent) -> Void
    ) {
        if isTouchDisabled {
            if isTouching {
                isTouching = false
                handMarker.marker.setColor(handMarker.defaultColor)
                print("\(handMarker.displayName) 터치 비활성화로 접촉 상태 초기화")
            }

            return
        }
        
        // 접촉 판정
        let handPosition = handMarker.marker.position(relativeTo: nil)
        let distance = simd_distance(handPosition, targetPosition)

        // 접촉 시작
        if !isTouching && distance < SceneConfig.touchStartThreshold {
            isTouching = true

            // 디버그 로그 출력
            print("\(handMarker.displayName) 캐릭터 접촉 시작")
            print("\(handMarker.displayName) distance:", distance)

            // 접촉된 손가락의 마커 색상 변경
            handMarker.marker.setColor(.yellow)
            // 접촉 시작 이벤트 및 손 정보 반환
            onEvent(.touchBegan(hand: handMarker.side))
        }

        // 접촉 종료
        if isTouching && distance > SceneConfig.touchEndThreshold {
            isTouching = false

            // 디버글 로그 출력
            print("\(handMarker.displayName) 캐릭터 접촉 종료")
            print("\(handMarker.displayName) distance:", distance)

            // 접촉 종료된 손가락의 마커 색상 변경
            handMarker.marker.setColor(handMarker.defaultColor)
            // 접촉 종료 이벤트 및 손 정보 반환
            onEvent(.touchEnded(hand: handMarker.side))
        }
    }

    // 캐릭터 위치 구하기
    // 시각적 중심점에 맞추어 Entity의 좌표값 반환
    private func characterTargetPosition(
        character: Entity,
        touchState: TouchState
    ) -> SIMD3<Float> {
        // bounds: 캐릭터 시각적 중심점, 캐릭터 기준점 계산
        let bounds = character.visualBounds(relativeTo: nil)

        if SceneConfig.shouldPrintBoundsInfo && !touchState.hasPrintedBoundsInfo {
            touchState.hasPrintedBoundsInfo = true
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
