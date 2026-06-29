// 변수 상수화
// 자주 변할 수 있는 값 모아두기

import Foundation

enum SceneConfig {
    static let characterEntityName = "ovo" // character
    static let fullyImmersiveSignName = "full_sign"
    
    // 시연용 플래그
    static let shouldReplayIntroFlow = true
    static let shouldReplayTutorial = true

    // 0.0 = 캐릭터 visualBounds의 중앙
    static let targetHeightOffsetRatio: Float = 0.0

    // 거리 기반 접촉 판정 기준
    static let touchStartThreshold: Float = 0.05
    static let touchEndThreshold: Float = 0.06

    // 디버그 마커 크기
    static let touchDebugMarkerRadius: Float = 0.04
    static let fingerTipMarkerRadius: Float = 0.025

    static let shouldShowDebugMarkers = false
    static let shouldShowFingerTipMarkers = false
    static let shouldPrintBoundsInfo = true
    static let shouldShowDebugConsole = false // 이거 끄면 디버그 콘솔 안보임
    static let shouldShowOpenSourceLicense = false
    static let shouldShowPrivacyPolicy = false
    
    // 애니메이션 / 이동 설정
    static let ovoRootEntityName = "OVORootEntity"
    static let billboardRootName = "BillboardRoot"
    static let motionRootName = "MotionRoot"
    static let bobbingPivotName = "BobbingPivot"
    static let yaruRootName = "YaruRoot"

    // 공중섬 설정
    static let fullSceneName = "full"
    static let fullScenePosition: SIMD3<Float> = [0, 0, -1.0]
    static let mixedIslandModelName = "mixed_house"
    static let fullIslandModelName = "full_sign"
    static let islandRootEntityName = "IslandRootEntity"
    static let islandVisualRootName = "IslandVisualRoot"
    static let islandPanelAnchorName = "IslandPanelAnchor"
    static let islandPosition:  SIMD3<Float> = [0.8, 1.2, -2.5] // 수정 필요
    static let islandModelScale: SIMD3<Float> = [0.01, 0.01, 0.01]
    static let fullIslandModelYaw: Float = -0.4548707
    static let islandPanelOffset: SIMD3<Float> = [0.6, 0, 0]
    static let islandMinimumHeight: Float = 0.6
    static let islandMaximumHeight: Float = 3.0
    static let islandHorizontalLimitX: Float = 3.0
    static let islandHorizontalLimitZ: Float = 3.0
    static let islandBobbingAmplitude: Float = 0.03
    static let islandBobbingDuration: TimeInterval = 1.8

    // 캐릭터 스케일 -> 추후 캐릭터 수정 시 삭제 가능
    static let characterScale: SIMD3<Float> = [0.0009, 0.0009, 0.0009]
    static let characterPosition: SIMD3<Float> = [0, 1.2, -1.0]
    
    // 캐릭터를 손바닥 위로 이동시킬 때 위로 띄우는 높이
    static let characterPalmYOffset: Float = 0.10

    // 손바닥 이동 트리거 재발송 거리 기준
    static let palmRepositionThreshold: Float = 0.05
    // 손바닥 이동 트리거 재발송 시간 간격
    static let palmRepositionCooldown: TimeInterval = 0.25
    // 손바닥 제스처가 이 시간 이상 끊기면 따라가기를 중단
    static let palmGestureCancelDelay: TimeInterval = 2.0
    
    // wrist에서 손가락 뿌리 쪽으로 어느 정도 이동할지
    static let palmTargetBlendFromWrist: Float = 0.78
    // 손가락 방향으로 추가 보정
    static let palmTargetForwardOffset: Float = 0.035
    // 손바닥 normal 방향으로 살짝 띄우기
    static let palmTargetSurfaceOffset: Float = 0.015
    
    // 손바닥이 위를 향했다고 판단하는 기준
    // palmUpDot은 손바닥 normal과 world up vector의 내적값
    // 1.0에 가까울수록 위를 향함
    static let palmUpDotEnterThreshold: Float = 0.65
    static let palmUpDotExitThreshold: Float = 0.45

    // 손가락이 벌어져 있는지 판단하는 기준
    // 손가락 끝 사이 거리를 손바닥 너비로 나눈 값
    static let fingerSpreadEnterThreshold: Float = 0.7
    static let fingerSpreadExitThreshold: Float = 0.6

    // 손가락이 실제로 곧게 펴졌는지
    static let fingerStraightnessEnterThreshold: Float = 0.9
    static let fingerStraightnessExitThreshold: Float = 0.8

    // 엄지와 검지가 너무 붙어 있지 않은지 확인
    static let thumbIndexSpreadEnterThreshold: Float = 0.5
    static let thumbIndexSpreadExitThreshold: Float = 0.4

    // 포즈가 이 시간 이상 유지되어야 최종 이벤트 발생
    static let openPalmHoldDuration: TimeInterval = 1.0

    // 포즈 디버그 로그 출력 간격
    static let poseDebugLogInterval: TimeInterval = 3.0

    // 포즈 디버그 마커
    static let shouldShowPoseDebugMarkers = false
    static let shouldPrintPoseDebugLog = true

    static let palmCenterMarkerRadius: Float = 0.025
    static let palmNormalMarkerRadius: Float = 0.018
    static let palmNormalMarkerDistance: Float = 0.12

    // 손바닥 normal 방향이 반대로 잡히면 true/false를 바꿔서 보정
    // 테스트 중 palmUpDot이 손바닥 위에서 -값으로 나오면 해당 손 값을 반대로 바꾸면 됨
    static let flipPalmNormalForLeftHand = false
    static let flipPalmNormalForRightHand = true
    
    // MARK: - Petting Gesture
    
    // 터치보다 넓은 쓰다듬기 감지 범위
    static let pettingStartThreshold: Float = 0.06
    static let pettingEndThreshold: Float = 0.10

    // 한 프레임에서 이 정도 이상 움직였을 때만 움직임으로 인정
    static let pettingMinimumFrameMovementDelta: Float = 0.00025

    // 누적 이동 거리가 이 값 이상이어야 쓰다듬기 후보
    static let pettingMinimumTotalMovement: Float = 0.025

    static let pettingDirectionChangeThreshold = 1

    // 좌우/위아래 중 더 우세한 방향을 쓰다듬기 방향으로 보기
    static let pettingAxisDominanceRatio: Float = 1.0
    
    // 쓰다듬기 움직임이 이 시간 이상 없으면 쓰다듬기 종료로 판단
    static let pettingEndGraceDuration: TimeInterval = 0.6

    // 쓰다듬기 이벤트 쿨다운
    static let pettingEventCooldown: TimeInterval = 0.5
    
    // 쓰다듬기 감지 후 터치 억제 시간
    static let pettingTouchSuppressionDuration: TimeInterval = 0.45
    
    // 가까이 들어와도 바로 터치하지 않고 기다리는 시간
    static let touchCandidateDelay: TimeInterval = 0.08
    
    // 아주 가까우면 기다리지 않고 바로 터치
    static let immediateTouchStartThreshold: Float = 0.045

    // 쓰다듬기성 움직임이 최근에 있으면 터치로 넘기지 않음
    static let pettingRecentMovementDuration: TimeInterval = 0.12

    // intensity 계산 기준. 누적 이동량이 0.10m 이상이면 intensity 1.0
    static let pettingIntensityReferenceMovement: Float = 0.10
    
    // Sound Source
    static let backGroundSound = "loop_sound.wav"
    static let natureSound = "dbsound-avala-nature-landscape-trekking-246777.mp3"
    static let creature1 = "daviddumaisaudio-high-tech-spectral-creature-194036.mp3"
    static let creatrue2 = "freesound_community-game-creature-90736.mp3"
}
