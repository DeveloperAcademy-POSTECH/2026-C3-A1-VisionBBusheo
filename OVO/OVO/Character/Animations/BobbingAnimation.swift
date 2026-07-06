// 캐릭터 둥실거림(bobbing).
//
// RealityKit 애니메이션 대신 매 프레임 사인 곡선으로 y를 직접 구동한다
// (InteractionCore.BobbingMotion). 위상이 연속이고 진폭이 지수 평활로
// 수렴하므로, 손이 가까워져 진폭 목표가 줄어도 움직임이 끊기지 않는다.

import Foundation
import InteractionCore
import RealityKit

extension CharacterController {
    func startBobbing() {
        guard let bobbingPivot else {
            print("BobbingAnimation: bobbingPivot이 연결되지 않았습니다.")
            return
        }

        // 현재 위치에서 자연스럽게 이어지도록 위상을 맞춘다
        bobbingMotion.resume(matchingOffset: bobbingPivot.position.y)
        isBobbingActive = true
        print("[Bobbing]: start")
    }

    func pauseBobbing() {
        isBobbingActive = false
        print("[Bobbing]: pause")
    }

    func stopBobbingForInterrupt() {
        isBobbingActive = false
        print("[Bobbing]: interrupt stop")
    }

    func resetBobbing() {
        isBobbingActive = false
        bobbingPivot?.position = .zero
        bobbingMotion.resume(matchingOffset: 0)
        print("[Bobbing]: reset")
    }

    // 매 프레임 호출 (RealitySceneCoordinator의 씬 업데이트 구독)
    func updateBobbing(deltaTime: TimeInterval) {
        guard isBobbingActive, let bobbingPivot else {
            return
        }

        let targetAmplitude = isHandNearCharacter
            ? AnimationConfig.bobbingCalmAmplitude
            : AnimationConfig.bobbingAmplitude

        let offsetY = bobbingMotion.advance(
            deltaTime: deltaTime,
            targetAmplitude: targetAmplitude,
            halfPeriod: AnimationConfig.bobbingDuration,
            smoothingTimeConstant: AnimationConfig.bobbingAmplitudeSmoothingTau
        )

        bobbingPivot.position = [0, offsetY, 0]
    }

    // 손-캐릭터 표면 최소 거리를 받아 bobbing 진폭 목표를 갱신한다.
    // 히스테리시스를 두어 경계에서 목표가 흔들리지 않게 한다
    func updateHandProximity(minSurfaceDistance: Float) {
        if isHandNearCharacter {
            if minSurfaceDistance > AnimationConfig.bobbingCalmExitDistance {
                isHandNearCharacter = false
            }
        } else {
            if minSurfaceDistance < AnimationConfig.bobbingCalmEnterDistance {
                isHandNearCharacter = true
            }
        }
    }
}
