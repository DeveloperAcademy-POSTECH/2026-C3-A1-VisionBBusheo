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
    var inactivityReturnTask: Task<Void, Never>?
    var spawnPassiveActionTask: Task<Void, Never>?
    var turnController: AnimationPlaybackController?
    var pendingYaruCommand: YaruPendingCommand?
    var soundEffectVolume: Double = 80
    var billboard = BillboardComponent()

    private let behaviorTracker = CharacterBehaviorTracker()
    private var activeTouchCount = 0
    private var initialSpawnPosition: SIMD3<Float>?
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
        initialSpawnPosition = rootEntity.position(relativeTo: nil)
        character.components.remove(BillboardComponent.self)

        playAppearAnimation()
        recordInteractionAndScheduleReturn()
    }

    // coordinator에서 전달받는 이벤트
    func handle(_ trigger: CharacterReactionTrigger) {
        switch trigger {
        case .touchedByHand:
            activeTouchCount += 1
            let action = behaviorTracker.nextTouchAction()
            scheduleInactivityReturn()
            playTouchAnimation(action: action)

        case .releasedByHand:
            activeTouchCount = max(activeTouchCount - 1, 0)
            recordInteractionAndScheduleReturn()
            releaseTouchAnimation()

        case .openPalmUpPresented(_, let palmPosition):
            recordInteractionAndScheduleReturn()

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
        cancelInactivityReturn()
        cancelSpawnPassiveAction()
        resetBobbing()

        rootEntity?.position = SceneConfig.characterPosition
        billboardRoot?.transform = Transform()
        motionRoot?.transform = Transform()
        bobbingPivot?.transform = Transform()
        yaruRoot?.transform = Transform()

        playAppearAnimation()
        recordInteractionAndScheduleReturn()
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
            scheduleSpawnPassiveActionIfNeeded()

        case .touched:
            cancelSpawnPassiveAction()
            break

        case .gliding:
            cancelSpawnPassiveAction()
            break

        case .movingToHand:
            cancelSpawnPassiveAction()
            print("캐릭터 손 위 이동 상태 진입")
        }
    }

    private func recordInteractionAndScheduleReturn() {
        behaviorTracker.recordInteraction()
        cancelSpawnPassiveAction()
        scheduleInactivityReturn()
    }

    private func scheduleInactivityReturn() {
        guard let interactionAt = behaviorTracker.lastInteractionAt else {
            return
        }

        inactivityReturnTask?.cancel()
        inactivityReturnTask = Task { @MainActor in
            let nanoseconds = UInt64(
                AnimationConfig.inactivityReturnDelay * 1_000_000_000
            )

            do {
                try await Task.sleep(nanoseconds: nanoseconds)
            } catch {
                return
            }

            guard !Task.isCancelled,
                  behaviorTracker.isLatestInteraction(interactionAt),
                  activeTouchCount == 0
            else {
                return
            }

            print("[Behavior]: 무상호작용 복귀 glide 시작")
            playGlideAnimation(to: initialSpawnPosition ?? SceneConfig.characterPosition)
        }
    }

    private func cancelInactivityReturn() {
        inactivityReturnTask?.cancel()
        inactivityReturnTask = nil
    }

    private func scheduleSpawnPassiveActionIfNeeded() {
        guard spawnPassiveActionTask == nil,
              currentState == .idle,
              activeTouchCount == 0,
              appearTask == nil,
              glideTask == nil,
              yaruActionTask == nil,
              isAtInitialSpawnPosition()
        else {
            return
        }

        spawnPassiveActionTask = Task { @MainActor in
            let delay = Double.random(
                in: AnimationConfig.spawnPassiveActionMinDelay...AnimationConfig.spawnPassiveActionMaxDelay
            )
            let nanoseconds = UInt64(delay * 1_000_000_000)

            do {
                try await Task.sleep(nanoseconds: nanoseconds)
            } catch {
                return
            }

            self.spawnPassiveActionTask = nil

            guard !Task.isCancelled,
                  self.currentState == .idle,
                  self.activeTouchCount == 0,
                  self.appearTask == nil,
                  self.glideTask == nil,
                  self.yaruActionTask == nil,
                  self.isAtInitialSpawnPosition()
            else {
                return
            }

            print("[Behavior]: 스폰 대기 소극 액션 재생")
            self.playRandomPassiveYaruAction()
        }
    }

    private func cancelSpawnPassiveAction() {
        spawnPassiveActionTask?.cancel()
        spawnPassiveActionTask = nil
    }

    private func isAtInitialSpawnPosition() -> Bool {
        guard let rootEntity,
              let initialSpawnPosition
        else {
            return false
        }

        return simd_distance(
            rootEntity.position(relativeTo: nil),
            initialSpawnPosition
        ) <= AnimationConfig.spawnPassiveActionDistanceTolerance
    }
}
