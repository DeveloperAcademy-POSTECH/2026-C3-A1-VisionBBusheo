import RealityKit
// interver 측정을 위한 foundation import
import Foundation

@MainActor
final class CharacterController {

    // MARK: - Properties

    var character: Entity?
    var rootEntity: Entity?
    var billboardRoot: Entity?
    var motionRoot: Entity?
    var bobbingPivot: Entity?
    var yaruRoot: Entity?
    var bobbingController: AnimationPlaybackController?
    var glideTask: Task<Void, Never>?
    var appearTask: Task<Void, Never>?
    var yaruActionTask: Task<Void, Never>?
    var turnController: AnimationPlaybackController?
    var pendingYaruCommand: YaruPendingCommand?
    var soundEffectVolume: Double = 80
    var billboard = BillboardComponent()

    private var currentState: CharacterState = .idle
    
    // 제스처 손 위치 저장
    private var carryingHand: HandSide?
    // 캐릭터를 마지막으로 이동시킨 손바닥 목표 위치
    private var lastPalmTargetPosition: SIMD3<Float>?
    // 마지막으로 캐릭터를 재이동시킨 시간
    private var lastPalmRetargetTime: Date?


    // MARK: - Public Methods

    // coordinator에서 캐릭터 연결
    func connect(
        to character: Entity,
        rootEntity: Entity,
        billboardRoot: Entity,
        motionRoot: Entity,
        bobbingPivot: Entity,
        yaruRoot: Entity
    ) {
        self.character = character
        self.rootEntity = rootEntity
        self.billboardRoot = billboardRoot
        self.motionRoot = motionRoot
        self.bobbingPivot = bobbingPivot
        self.yaruRoot = yaruRoot
        character.components.remove(BillboardComponent.self)

        playAppearAnimation()
    }

    // coordinator에서 전달받는 이벤트
    func handle(_ trigger: CharacterReactionTrigger) {
        switch trigger {
        case .touchedByHand(let hand):
            guard !isTouchDisabled(for: hand) else {
                print("제스처를 취한 손의 터치 시작 무시:", hand.displayName)
                return
            }

            playTouchAnimation()

        case .releasedByHand(let hand):
            guard !isTouchDisabled(for: hand) else {
                print("제스처를 취한 손의 터치 종료 무시:", hand.displayName)
                return
            }
            
            releaseTouchAnimation()

        case .openPalmUpPresented(let hand, let palmPosition):
            carryingHand = hand
            lastPalmTargetPosition = nil
            lastPalmRetargetTime = nil
            
            // 기존 캐릭터 이동 함수 분리
            moveCharacterToPalm(
                palmPosition: palmPosition,
                // force: true인 경우 -> 처음 손바닥 제스처가 감지된 순간
                force: true
            )
            
        case .openPalmUpUpdated(let hand, let palmPosition):
            guard carryingHand == hand else {
                return
            }
            
            moveCharacterToPalm(
                palmPosition: palmPosition,
                // force: false인 경우 -> 손바닥 제스처가 유지되는 중
                force: false
            )
            
        // 제스처 인식이 종료되었을 때 touch 액션 다시 허용, 손바닥 위치 추적 정보 초기화
        case .openPalmUpEnded(let hand):
            if carryingHand == hand {
                carryingHand = nil
                lastPalmTargetPosition = nil
                lastPalmRetargetTime = nil
            }
        }
    }
    
    private func moveCharacterToPalm(
        palmPosition: SIMD3<Float>,
        force: Bool
    ) {
        let palmHoverYOffset =
            SceneConfig.characterPalmYOffset +
            AnimationConfig.bobbingAmplitude

        let targetPosition = palmPosition + [
            0,
            palmHoverYOffset,
            0
        ]

        // 제스처가 처음이 아니라면 조건에 맞는지 확인
        // 제스처가 처음이라면 거리/cooldown 조건을 무시하고 무조건 이동
        if !force {
            if let lastPalmTargetPosition {
                let movedDistance = simd_distance(
                    lastPalmTargetPosition,
                    targetPosition
                )

                // 이동한 거리가 palmRepositionThreshold보다 작다면 종료
                guard movedDistance >= SceneConfig.palmRepositionThreshold else {
                    return
                }
            }

            if let lastPalmRetargetTime {
                let elapsed = Date().timeIntervalSince(lastPalmRetargetTime)

                // palmRepositionCooldown보다 적은 시간동안 이동했다면 종료
                guard elapsed >= SceneConfig.palmRepositionCooldown else {
                    return
                }
            }
        }

        lastPalmTargetPosition = targetPosition
        lastPalmRetargetTime = Date()

        // 목표 위치에 따라 이동
        playGlideAnimation(to: targetPosition)
    }
    
    // 제스처 취하고 있는 손 비활성화
    func isTouchDisabled(for hand: HandSide) -> Bool {
        carryingHand == hand
    }
    
    func resetPosition() {
        if queueYaruCommand(.resetPosition) {
            return
        }

        resetPositionImmediately()
    }

    func resetPositionImmediately() {
        // 손 제스처 관련 변수 초기화
        carryingHand = nil
        lastPalmTargetPosition = nil
        lastPalmRetargetTime = nil
        
        interruptAppear()
        interruptGlide()
        resetBobbing()

        rootEntity?.position = SceneConfig.characterPosition
        billboardRoot?.transform = Transform()
        motionRoot?.transform = Transform()
        bobbingPivot?.transform = Transform()
        yaruRoot?.transform = Transform()

        playAppearAnimation()
    }


    // MARK: - State

    func transition(to newState: CharacterState, force: Bool = false) {
        guard force || currentState != newState else {
            return
        }

        currentState = newState

        switch newState {
        case .idle:
            playIdleAnimation()

        case .touched:
            break

        case .gliding:
            break

        case .movingToHand:
            print("캐릭터 손 위 이동 상태 진입")
        }
    }
}
