// 변수 상수화
// 자주 변할 수 있는 값 모아두기

import Foundation

enum SceneConfig {
    static let immersiveSceneName = "mixed" // Immersive
    static let characterEntityName = "ovo" // character
    static let fullyImmersiveSignName = "full_sign"

    // 0.0 = 캐릭터 visualBounds의 중앙
    static let targetHeightOffsetRatio: Float = 0.0

    // 거리 기반 접촉 판정 기준
    static let touchStartThreshold: Float = 0.04
    static let touchEndThreshold: Float = 0.05

    // 디버그 마커 크기
    static let touchDebugMarkerRadius: Float = 0.04
    static let fingerTipMarkerRadius: Float = 0.025

    static let shouldShowDebugMarkers = true
    static let shouldPrintBoundsInfo = true
    
    // 애니메이션 / 이동 설정
    static let controlCubeName = "control_cube"
    static let controlCubeSize: Float = 0.2
    static let orbitCenter: SIMD3<Float> = [0, 1.5, -1.5]
    static let orbitRadius: Float = 0.5
    static let islandPosition:  SIMD3<Float> = [1.2, 0.5, -0.8] // 수정 필요

    // 캐릭터 스케일 -> 추후 캐릭터 수정 시 삭제 가능
    static let characterScale: SIMD3<Float> = [0.001, 0.001, 0.001]
}
