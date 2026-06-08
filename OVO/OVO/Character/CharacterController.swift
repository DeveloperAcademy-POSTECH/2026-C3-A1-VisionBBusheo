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
    private var carryingHand: HandSide?
    private var lastPalmTargetPosition: SIMD3<Float>?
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
        case .touchedByHand(let hand):
            guard !isTouchDisabled(for: hand) else {
                print("제스처 중인 손의 터치 시작 무시: \(hand.displayName)")
                return
            }

            activeTouchCount += 1
            let action = behaviorTracker.nextTouchAction()
            scheduleInactivityReturn()
            playTouchAnimation(action: action)

        case .releasedByHand(let hand):
            guard !isTouchDisabled(for: hand) else {
                print("제스처 중인 손의 터치 종료 무시: \(hand.displayName)")
                return
            }

            activeTouchCount = max(activeTouchCount - 1, 0)
            recordInteractionAndScheduleReturn()
            releaseTouchAnimation()

        case .openPalmUpPresented(let hand, let palmPosition):
            carryingHand = hand
            lastPalmTargetPosition = nil
            lastPalmRetargetTime = nil

            moveCharacterToPalm(
                palmPosition: palmPosition,
                force: true
            )

        case .openPalmUpUpdated(let hand, let palmPosition):
            guard carryingHand == hand else {
                return
            }

            moveCharacterToPalm(
                palmPosition: palmPosition,
                force: false
            )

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
        let palmHoverYOffset = SceneConfig.characterPalmYOffset
            + AnimationConfig.bobbingAmplitude

        let targetPosition = palmPosition + [
            0,
            palmHoverYOffset,
            0
        ]

        if !force {
            if let lastPalmTargetPosition {
                let movedDistance = simd_distance(
                    lastPalmTargetPosition,
                    targetPosition
                )

                guard movedDistance >= SceneConfig.palmRepositionThreshold else {
                    return
                }
            }

            if let lastPalmRetargetTime {
                let elapsed = Date().timeIntervalSince(lastPalmRetargetTime)

                guard elapsed >= SceneConfig.palmRepositionCooldown else {
                    return
                }
            }
        }

        lastPalmTargetPosition = targetPosition
        lastPalmRetargetTime = Date()
        recordInteractionAndScheduleReturn()
        playGlideAnimation(to: targetPosition)
    }

    func isTouchDisabled(for hand: HandSide) -> Bool {
        carryingHand == hand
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
        carryingHand = nil
        lastPalmTargetPosition = nil
        lastPalmRetargetTime = nil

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
        print("[캐릭터 상태]: \(oldState.debugName) -> \(newState.debugName)")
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

    func shouldPlayGlideStartSound() -> Bool {
        currentState != .gliding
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

            print("[캐릭터 행동]: 1분 동안 상호작용 없음, 처음 스폰 위치로 복귀 시작")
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
            print("[캐릭터 상태]: 소극 액션 예약됨 - \(String(format: "%.1f", delay))초 뒤")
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

            print("[캐릭터 행동]: 무상호작용 중 소극 액션 재생")
            self.playRandomPassiveYaruAction()
        }
    }

    private func cancelPassiveAction() {
        if passiveActionTask != nil {
            print("[캐릭터 상태]: 예약된 소극 액션 취소")
        }

        passiveActionTask?.cancel()
        passiveActionTask = nil
    }

    private func allowPassiveAction() {
        let changed = !isPassiveActionAllowed
        isPassiveActionAllowed = true

        if changed {
            print("[캐릭터 플래그]: 소극액션허용 꺼짐 -> 켜짐")
            printStateSnapshot()
        }

        schedulePassiveActionIfNeeded()
    }

    private func disallowPassiveAction() {
        let changed = isPassiveActionAllowed
        isPassiveActionAllowed = false

        if changed {
            print("[캐릭터 플래그]: 소극액션허용 켜짐 -> 꺼짐")
            printStateSnapshot()
        }

        cancelPassiveAction()
    }

    func beginInteraction(keepsPassiveActionAllowed: Bool = false) {
        let changed = !isInteracting
        isInteracting = true

        if changed {
            print("[캐릭터 플래그]: 상호작용중 꺼짐 -> 켜짐")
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
            print("[캐릭터 플래그]: 상호작용중 켜짐 -> 꺼짐")
            printStateSnapshot()
        }
    }

    private func printStateSnapshot() {
        print(
            "[캐릭터 상태]: 현재=\(currentState.debugName), 소극액션허용=\(isPassiveActionAllowed.koreanText), 상호작용중=\(isInteracting.koreanText), 터치중인손수=\(activeTouchCount)"
        )
    }
}

private extension CharacterState {
    var debugName: String {
        switch self {
        case .idle:
            "대기"
        case .touched:
            "터치됨"
        case .gliding:
            "글라이드 중"
        case .movingToHand(let handSide):
            "손 위 이동(\(handSide.displayName))"
        }
    }
}

private extension Bool {
    var koreanText: String {
        self ? "켜짐" : "꺼짐"
    }
}
