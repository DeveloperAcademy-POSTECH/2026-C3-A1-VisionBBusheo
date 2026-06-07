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
    var turnController: AnimationPlaybackController?
    var pendingYaruCommand: YaruPendingCommand?
    var soundEffectVolume: Double = 80
    var billboard = BillboardComponent()

    private let behaviorTracker = CharacterBehaviorTracker()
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
            let action = behaviorTracker.nextTouchAction()
            playTouchAnimation(action: action)

        case .releasedByHand:
            behaviorTracker.recordInteraction()
            releaseTouchAnimation()

        case .openPalmUpPresented(_, let palmPosition):
            behaviorTracker.recordInteraction()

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
            break

        case .gliding:
            break

        case .movingToHand:
            print("캐릭터 손 위 이동 상태 진입")
        }
    }
}
