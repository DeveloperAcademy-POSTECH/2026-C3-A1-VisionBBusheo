import Foundation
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
    var passiveActionTask: Task<Void, Never>?
    var turnController: AnimationPlaybackController?
    var pendingYaruCommand: YaruPendingCommand?
    var soundEffectVolume: Double = 80
    var billboard = BillboardComponent()

    private let behaviorTracker = CharacterBehaviorTracker()
    private var activeTouchCount = 0
    private var initialSpawnPosition: SIMD3<Float>?
    private var isPassiveActionAllowed = false
    private var isInteracting = false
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

        beginInteraction(keepsPassiveActionAllowed: true)
        playAppearAnimation()
        recordInteractionAndScheduleReturn()
        allowPassiveAction()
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
        cancelPassiveAction()
        resetBobbing()

        rootEntity?.position = SceneConfig.characterPosition
        billboardRoot?.transform = Transform()
        motionRoot?.transform = Transform()
        bobbingPivot?.transform = Transform()
        yaruRoot?.transform = Transform()

        beginInteraction(keepsPassiveActionAllowed: true)
        playAppearAnimation()
        recordInteractionAndScheduleReturn()
        allowPassiveAction()
    }


    // MARK: - State

    func transition(to newState: CharacterState, force: Bool = false) {
        guard force || currentState != newState else {
            return
        }

        let oldState = currentState
        currentState = newState
        print("[CharacterState]: \(oldState.debugName) -> \(newState.debugName)")
        printStateSnapshot()

        switch newState {
        case .idle:
            endInteraction()
            playIdleAnimation()
            allowPassiveAction()

        case .touched:
            cancelPassiveAction()
            break

        case .gliding:
            cancelPassiveAction()
            break

        case .movingToHand:
            cancelPassiveAction()
            print("캐릭터 손 위 이동 상태 진입")
        }
    }

    private func recordInteractionAndScheduleReturn() {
        behaviorTracker.recordInteraction()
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
            allowPassiveAction()
            playGlideAnimation(
                to: initialSpawnPosition ?? SceneConfig.characterPosition,
                keepsPassiveActionAllowed: true
            )
        }
    }

    private func cancelInactivityReturn() {
        inactivityReturnTask?.cancel()
        inactivityReturnTask = nil
    }

    private func schedulePassiveActionIfNeeded() {
        guard passiveActionTask == nil,
              isPassiveActionAllowed,
              !isInteracting,
              currentState == .idle,
              activeTouchCount == 0,
              appearTask == nil,
              glideTask == nil,
              yaruActionTask == nil
        else {
            return
        }

        passiveActionTask = Task { @MainActor in
            let delay = Double.random(
                in: AnimationConfig.passiveActionMinDelay...AnimationConfig.passiveActionMaxDelay
            )
            print("[CharacterState]: passive action scheduled in \(String(format: "%.1f", delay))s")
            let nanoseconds = UInt64(delay * 1_000_000_000)

            do {
                try await Task.sleep(nanoseconds: nanoseconds)
            } catch {
                return
            }

            self.passiveActionTask = nil

            guard !Task.isCancelled,
                  self.isPassiveActionAllowed,
                  !self.isInteracting,
                  self.currentState == .idle,
                  self.activeTouchCount == 0,
                  self.appearTask == nil,
                  self.glideTask == nil,
                  self.yaruActionTask == nil
            else {
                return
            }

            print("[Behavior]: 무상호작용 소극 액션 재생")
            self.playRandomPassiveYaruAction()
        }
    }

    private func cancelPassiveAction() {
        if passiveActionTask != nil {
            print("[CharacterState]: passive action canceled")
        }

        passiveActionTask?.cancel()
        passiveActionTask = nil
    }

    private func allowPassiveAction() {
        let changed = !isPassiveActionAllowed
        isPassiveActionAllowed = true

        if changed {
            print("[CharacterFlag]: isPassiveActionAllowed false -> true")
            printStateSnapshot()
        }

        schedulePassiveActionIfNeeded()
    }

    func disallowPassiveAction() {
        let changed = isPassiveActionAllowed
        isPassiveActionAllowed = false

        if changed {
            print("[CharacterFlag]: isPassiveActionAllowed true -> false")
            printStateSnapshot()
        }

        cancelPassiveAction()
    }

    func beginInteraction(keepsPassiveActionAllowed: Bool = false) {
        let changed = !isInteracting
        isInteracting = true

        if changed {
            print("[CharacterFlag]: isInteracting false -> true")
            printStateSnapshot()
        }

        if keepsPassiveActionAllowed {
            cancelPassiveAction()
        } else {
            disallowPassiveAction()
        }
    }

    func endInteraction() {
        let changed = isInteracting
        isInteracting = false

        if changed {
            print("[CharacterFlag]: isInteracting true -> false")
            printStateSnapshot()
        }
    }

    private func printStateSnapshot() {
        print(
            "[CharacterState]: state=\(currentState.debugName), passiveAllowed=\(isPassiveActionAllowed), interacting=\(isInteracting), activeTouchCount=\(activeTouchCount)"
        )
    }
}

private extension CharacterState {
    var debugName: String {
        switch self {
        case .idle:
            "idle"
        case .touched:
            "touched"
        case .gliding:
            "gliding"
        case .movingToHand(let handSide):
            "movingToHand(\(handSide))"
        }
    }
}
