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
                isInPettingRange: &touchState.isLeftInPettingRange,
                touchCandidateStartedAt: &touchState.leftTouchCandidateStartedAt,
                pettingState: touchState.leftPettingState,
                isTouchDisabled: isTouchDisabled(handMarkers.left.side),
                onEvent: onEvent
            )

            // 오른손의 상태 업데이트
            self.updateHandTouch(
                handMarker: handMarkers.right,
                targetPosition: targetPosition,
                isTouching: &touchState.isRightTouching,
                isInPettingRange: &touchState.isRightInPettingRange,
                touchCandidateStartedAt: &touchState.rightTouchCandidateStartedAt,
                pettingState: touchState.rightPettingState,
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
        isInPettingRange: inout Bool,
        touchCandidateStartedAt: inout Date?,
        pettingState: PettingGestureState,
        isTouchDisabled: Bool,
        onEvent: @escaping (CharacterInteractionEvent) -> Void
    ) {
        if isTouchDisabled {
            if isTouching {
                isTouching = false
                handMarker.marker.setColor(handMarker.defaultColor)
                print("\(handMarker.displayName) 터치 비활성화로 접촉 상태 초기화")
                onEvent(.touchEnded(hand: handMarker.side))
            }

            isInPettingRange = false
            touchCandidateStartedAt = nil
            pettingState.reset()
            return
        }

        let handPosition = handMarker.marker.position(relativeTo: nil)
        let distance = simd_distance(handPosition, targetPosition)
        let now = Date()

        // 1. 쓰다듬기 가능 범위 진입
        if !isInPettingRange && distance < SceneConfig.pettingStartThreshold {
            isInPettingRange = true
            pettingState.reset(with: handPosition)

            print("\(handMarker.displayName) 쓰다듬기 감지 범위 진입")
        }

        // 2. 쓰다듬기 가능 범위 이탈
        if isInPettingRange && distance > SceneConfig.pettingEndThreshold {
            isInPettingRange = false
            touchCandidateStartedAt = nil

            if pettingState.isPettingActive {
                print("\(handMarker.displayName) 쓰다듬기 범위 이탈로 종료")

                pettingState.markPettingEnded()

                onEvent(
                    .pettingEnded(
                        hand: handMarker.side
                    )
                )
            } else {
                pettingState.reset()
            }

            print("\(handMarker.displayName) 쓰다듬기 감지 범위 이탈")
        }

        // 3. 쓰다듬기 감지: 터치보다 먼저 검사
        if isInPettingRange {
            if let result = pettingState.update(currentPosition: handPosition) {
                print(
                    "\(handMarker.displayName) 쓰다듬기 감지 axis:",
                    result.axis,
                    "intensity:",
                    result.intensity
                )

                // 쓰다듬기가 잡히면 터치 후보는 취소
                touchCandidateStartedAt = nil

                // 이미 터치 상태였다면 종료
                if isTouching {
                    isTouching = false
                    handMarker.marker.setColor(handMarker.defaultColor)

                    print("\(handMarker.displayName) 쓰다듬기 감지로 터치 상태 종료")
                    onEvent(.touchEnded(hand: handMarker.side))
                }

                onEvent(
                    .pettingDetected(
                        hand: handMarker.side,
                        intensity: result.intensity
                    )
                )

                return
            }
            
            if pettingState.shouldEndPetting() {
                print("\(handMarker.displayName) 쓰다듬기 종료")

                pettingState.markPettingEnded()

                onEvent(
                    .pettingEnded(
                        hand: handMarker.side
                    )
                )
            }
        }

        // 4. 쓰다듬기 직후이면 터치로 넘기지 않음
        if pettingState.shouldSuppressTouch() {
            touchCandidateStartedAt = nil

            if isTouching {
                isTouching = false
                handMarker.marker.setColor(handMarker.defaultColor)

                print("\(handMarker.displayName) 쓰다듬기 움직임 중이므로 터치 상태 종료")
                onEvent(.touchEnded(hand: handMarker.side))
            }

            return
        }

        // 5. 터치 판정
        if !isTouching && distance < SceneConfig.touchStartThreshold {
            
            // 아주 가까우면 터치 후보 대기 없이 바로 터치
            if distance < SceneConfig.immediateTouchStartThreshold {
                isTouching = true
                touchCandidateStartedAt = nil

                print("\(handMarker.displayName) 캐릭터 즉시 접촉 시작")
                print("\(handMarker.displayName) distance:", distance)

                handMarker.marker.setColor(.yellow)
                onEvent(.touchBegan(hand: handMarker.side))
                return
            }

            // 일반 터치 범위에서는 아주 짧게만 기다림
            if touchCandidateStartedAt == nil {
                touchCandidateStartedAt = now
                return
            }

            guard let startedAt = touchCandidateStartedAt else {
                return
            }

            let candidateDuration = now.timeIntervalSince(startedAt)

            guard candidateDuration >= SceneConfig.touchCandidateDelay else {
                return
            }

            isTouching = true
            touchCandidateStartedAt = nil

            print("\(handMarker.displayName) 캐릭터 접촉 시작")
            print("\(handMarker.displayName) distance:", distance)

            handMarker.marker.setColor(.yellow)
            onEvent(.touchBegan(hand: handMarker.side))
        }

        if isTouching && distance > SceneConfig.touchEndThreshold {
            isTouching = false
            touchCandidateStartedAt = nil

            print("\(handMarker.displayName) 캐릭터 접촉 종료")
            print("\(handMarker.displayName) distance:", distance)

            handMarker.marker.setColor(handMarker.defaultColor)
            onEvent(.touchEnded(hand: handMarker.side))
        }

        if !isTouching && distance > SceneConfig.touchEndThreshold {
            touchCandidateStartedAt = nil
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
