import RealityKit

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
    var glideController: AnimationPlaybackController?
    var turnController: AnimationPlaybackController?
    var pendingYaruCommand: YaruPendingCommand?
    var selectedTouchAnimationVariant = AnimationConfig.defaultTouchAnimationVariant
    var soundEffectVolume: Double = 80
    var billboard = BillboardComponent()

    private var currentState: CharacterState = .idle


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
        case .touchedByHand:
            playTouchAnimation()

        case .releasedByHand:
            releaseTouchAnimation()

        case .openPalmUpPresented(_, let palmPosition):
            let palmHoverYOffset = SceneConfig.characterPalmYOffset
                + AnimationConfig.bobbingAmplitude

            playGlideAnimation(
                to: palmPosition + [
                    0,
                    palmHoverYOffset,
                    0
                ]
            )
        }
    }

    // coordinator에서 전달 받은 tap 이벤트 관리
    func handleTap(on _: Entity) {
        // control cube가 제거되어 현재는 tap 대상 엔티티를 처리하지 않음
    }

    func resetPosition() {
        if queueYaruCommand(.resetPosition) {
            return
        }

        resetPositionImmediately()
    }

    func resetPositionImmediately() {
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
            play(.touched)

        case .gliding:
            play(.idle)

        case .movingToHand:
            play(.climbOnHand)

            // 캐릭터가 손 위로 올라가는 이동 구현
            print("캐릭터 손 위 이동 상태 진입")
        }
    }

    private func play(_ animation: CharacterAnimationName) {
        guard let character else {
            print("CharacterController: character가 연결되지 않았습니다.")
            return
        }

        print("애니메이션 재생 요청:", animation.rawValue)
        print("연결된 캐릭터:", character.name)

        // TODO: 애니메이션 clip 재생 (하게 되나...?)
        //
        // 예시 방향:
        // 1. character.availableAnimations에서 animation.rawValue에 해당하는 clip 찾기
        // 2. character.playAnimation(...)
        //
        // 지금은 공전 / 둥둥 이동과 상태 전환 구조만 연결해둔 상태
    }
}
