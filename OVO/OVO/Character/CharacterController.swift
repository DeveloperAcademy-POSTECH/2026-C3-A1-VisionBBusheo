import Foundation
import InteractionCore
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
    // bobbing은 매 프레임 사인 곡선으로 직접 구동한다 (BobbingAnimation 참고)
    var bobbingMotion = BobbingMotion(
        initialAmplitude: AnimationConfig.bobbingAmplitude
    )
    var isBobbingActive = false
    // 손이 캐릭터 표면 근처에 있으면 bobbing 진폭을 줄인다
    var isHandNearCharacter = false
    var glideTask: Task<Void, Never>?
    var appearTask: Task<Void, Never>?
    var yaruActionTask: Task<Void, Never>?
    var petTask: Task<Void, Never>?
    var inactivityReturnTask: Task<Void, Never>?
    var passiveActionTask: Task<Void, Never>?
    var handFollowCancelTask: Task<Void, Never>?
    var turnController: AnimationPlaybackController?
    var pendingYaruCommand: YaruPendingCommand?
    var activeYaruActionPose: YaruActionPose?
    var petPose: PetAnimationPose?
    var bodyEntity: Entity?
    var eyesEntity: Entity?
    var petLevel: Int = 1
    var glideRunID = 0
    var soundEffectVolume: Double = 80
    var isAltTouchSoundEnabled = false
    var billboard = BillboardComponent()

    private let behaviorTracker = CharacterBehaviorTracker()
    private var activeTouchCount = 0
    private var initialSpawnPosition: SIMD3<Float>?
    private var isPassiveActionAllowed = false
    private var isInteracting = false
    private var currentState: CharacterState = .idle
    // 제스처를 취하고 있는 손 위치 저장
    private var carryingHand: HandSide?
    // 손바닥 제스처가 실제로 활성화된 동안만 해당 손의 터치를 막음
    private var touchDisabledHand: HandSide?
    // 캐릭터를 마지막으로 이동시킨 손바닥 목표 위치
    private var lastPalmTargetPosition: SIMD3<Float>?
    // 마지막으로 캐릭터를 재이동시킨 시간
    private var lastPalmRetargetTime: Date?
    private var hasPlayedHandFollowGlideSound = false
    var isLeftHandPettingActive = false
    var isRightHandPettingActive = false
    var isPetReleasePlaying = false
    // 쓰다듬기 반응(복귀 포함)이 끝난 시각. 직후 유예 동안 터치를 막는다
    var petReactionEndedAt: Date?
    // 스케일 복원의 기준값. connect 시점에 한 번 저장하고,
    // 애니메이션 도중 오염된 transform이 복원 기준이 되는 것을 막는다
    var restCharacterScale: SIMD3<Float>?
    var restYaruRootScale: SIMD3<Float>?
    var restBodyScale: SIMD3<Float>?
    var restEyesScale: SIMD3<Float>?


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
        bodyEntity = character.findEntity(named: AnimationConfig.petBodyEntityName)
        eyesEntity = character.findEntity(named: AnimationConfig.petEyesEntityName)
        character.components.remove(BillboardComponent.self)

        restCharacterScale = character.scale
        restYaruRootScale = yaruRoot.scale
        restBodyScale = bodyEntity?.scale
        restEyesScale = eyesEntity?.scale

        beginInteraction(keepsPassiveActionAllowed: true)
        playAppearAnimation()
        recordInteractionAndScheduleReturn()
        allowPassiveAction()
    }

    // coordinator에서 전달받는 이벤트
    func handle(_ trigger: CharacterReactionTrigger) {
        if isPetReleasePlaying {
            print("[Petting] 복귀 애니메이션 재생 중이라 새 입력을 무시합니다.")
            return
        }

        switch trigger {
        case .touchedByHand(let hand):
            guard !isTouchDisabled(for: hand) else {
//                print("제스처 중인 손의 터치 시작 무시: \(hand.displayName)")
                return
            }

            // 감지 계층의 게이트를 통과했더라도 컨트롤러에서 한 번 더 방어
            guard !isPokeSuppressed() else {
                print("[Petting] 쓰다듬기 진행/유예 중이라 터치 시작을 무시합니다.")
                return
            }

            activeTouchCount += 1
            let action = behaviorTracker.nextTouchAction()
            scheduleInactivityReturn()
            playTouchAnimation(action: action)

        case .releasedByHand(let hand):
            guard !isTouchDisabled(for: hand) else {
//                print("제스처 중인 손의 터치 종료 무시: \(hand.displayName)")
                return
            }

            activeTouchCount = max(activeTouchCount - 1, 0)
            recordInteractionAndScheduleReturn()
            releaseTouchAnimation()
            
        case .pettedByHand(let hand, let intensity):
            guard !isTouchDisabled(for: hand) else {
                return
            }

            recordInteractionAndScheduleReturn()

            print("[Petting] \(hand.displayName) 쓰다듬기 감지 / intensity:", intensity)
            startPettingAnimation(for: hand)

        case .pettingEnded(let hand):
            print("[Petting] \(hand.displayName) 쓰다듬기 종료")
            stopPettingAnimation(for: hand)

        case .openPalmUpPresented(let hand, let palmPosition):
            let isResumingHandFollow = carryingHand == hand
                && handFollowCancelTask != nil
            cancelHandFollowStop()

            if !isResumingHandFollow {
                hasPlayedHandFollowGlideSound = false
            }

            carryingHand = hand
            touchDisabledHand = hand
            lastPalmTargetPosition = nil
            lastPalmRetargetTime = nil

            // force: true인 경우 -> 처음 손바닥 제스처가 감지된 순간
            moveCharacterToPalm(
                palmPosition: palmPosition,
                force: true
            )

        case .openPalmUpUpdated(let hand, let palmPosition):
            guard carryingHand == hand else {
                return
            }

            cancelHandFollowStop()
            touchDisabledHand = hand

            // force: false인 경우 -> 손바닥 제스처가 유지되는 중
            moveCharacterToPalm(
                palmPosition: palmPosition,
                force: false
            )

        // 제스처 인식이 종료되었을 때 touch 액션 다시 허용, 손바닥 위치 추적 정보 초기화
        case .openPalmUpEnded(let hand):
            if touchDisabledHand == hand {
                touchDisabledHand = nil
            }

            if carryingHand == hand {
                scheduleHandFollowStop(for: hand)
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

                // palmRepositionCooldown보다 적은 시간 동안 이동했다면 종료
                guard elapsed >= SceneConfig.palmRepositionCooldown else {
                    return
                }
            }
        }

        lastPalmTargetPosition = targetPosition
        lastPalmRetargetTime = Date()
        recordInteractionAndScheduleReturn()
        playGlideAnimation(
            to: targetPosition,
            forceStartSound: shouldPlayHandFollowGlideSound()
        )
    }

    // 손바닥 제스처가 활성화된 손만 터치 비활성화
    func isTouchDisabled(for hand: HandSide) -> Bool {
        touchDisabledHand == hand
    }

    // 스케일을 connect 시점의 기준값으로 되돌린다.
    // 애니메이션 인터럽트가 겹치며 오염된 스케일이 남는 것(짜부)의 최종 방어선
    func restoreRestScales() {
        if let restYaruRootScale {
            yaruRoot?.scale = restYaruRootScale
        }

        if let restBodyScale {
            bodyEntity?.scale = restBodyScale
        }

        if let restEyesScale {
            eyesEntity?.scale = restEyesScale
        }

        if let restCharacterScale {
            character?.scale = restCharacterScale
        }
    }

    // 쓰다듬기 반응이 진행 중인지 (복귀 애니메이션 포함)
    var isPettingInProgress: Bool {
        petTask != nil
            || isPetReleasePlaying
            || isLeftHandPettingActive
            || isRightHandPettingActive
    }

    // 쓰다듬기 진행 중이거나 종료 직후 유예 동안 터치(찌르기)를 막는다.
    // "터치는 쓰다듬기 애니메이션이 끝난 후부터 감지"를 보장하는 게이트
    func isPokeSuppressed() -> Bool {
        if isPettingInProgress {
            return true
        }

        if let endedAt = petReactionEndedAt,
           Date().timeIntervalSince(endedAt) < SceneConfig.petEndTouchGraceDuration {
            return true
        }

        return false
    }

    func resetPosition() {
        guard !isPetReleasePlaying else {
            print("[Petting] 복귀 애니메이션이 끝난 뒤에 위치 리셋이 가능합니다.")
            return
        }

        if queueYaruCommand(.resetPosition) {
            return
        }

        resetPositionImmediately()
    }

    func resetPositionImmediately() {
        // 손 제스처 관련 변수 초기화
        cancelHandFollowStop()
        carryingHand = nil
        touchDisabledHand = nil
        lastPalmTargetPosition = nil
        lastPalmRetargetTime = nil
        hasPlayedHandFollowGlideSound = false
        isLeftHandPettingActive = false
        isRightHandPettingActive = false
        petReactionEndedAt = nil

        interruptAppear()
        interruptGlide()
        interruptPetAnimation()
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
//        print("[캐릭터 상태]: \(oldState.debugName) -> \(newState.debugName)")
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

        case .petting:
            cancelPassiveAction()
            break

        case .movingToHand:
            cancelPassiveAction()
//            print("캐릭터 손 위 이동 상태 진입")
        }
    }

    func shouldPlayGlideStartSound() -> Bool {
        currentState != .gliding
    }

    func recordInteractionAndScheduleReturn() {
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

//            print("[캐릭터 행동]: 1분 동안 상호작용 없음, 처음 스폰 위치로 복귀 시작")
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

    private func scheduleHandFollowStop(for hand: HandSide) {
        handFollowCancelTask?.cancel()
        handFollowCancelTask = Task { @MainActor in
            let nanoseconds = UInt64(
                SceneConfig.palmGestureCancelDelay * 1_000_000_000
            )

            do {
                try await Task.sleep(nanoseconds: nanoseconds)
            } catch {
                return
            }

            guard !Task.isCancelled,
                  carryingHand == hand
            else {
                return
            }

//            print("[캐릭터 행동]: \(hand.displayName) 손바닥 제스처 취소 유지, 현재 위치에서 따라가기 중단")
            stopFollowingHand()
        }
    }

    private func cancelHandFollowStop() {
        handFollowCancelTask?.cancel()
        handFollowCancelTask = nil
    }

    private func stopFollowingHand() {
        cancelHandFollowStop()
        carryingHand = nil
        touchDisabledHand = nil
        lastPalmTargetPosition = nil
        lastPalmRetargetTime = nil
        hasPlayedHandFollowGlideSound = false

        absorbMotionRootTranslationIntoRoot()
        interruptGlide()
        transition(to: .idle, force: true)
    }

    private func shouldPlayHandFollowGlideSound() -> Bool {
        guard !hasPlayedHandFollowGlideSound else {
            return false
        }

        hasPlayedHandFollowGlideSound = true
        return true
    }

    private func schedulePassiveActionIfNeeded() {
        guard passiveActionTask == nil,
              isPassiveActionAllowed,
              !isInteracting,
              currentState == .idle,
              activeTouchCount == 0,
              appearTask == nil,
              glideTask == nil,
              yaruActionTask == nil,
              petTask == nil
        else {
            return
        }

        passiveActionTask = Task { @MainActor in
            let delay = Double.random(
                in: AnimationConfig.passiveActionMinDelay...AnimationConfig.passiveActionMaxDelay
            )
//            print("[캐릭터 상태]: 소극 액션 예약됨 - \(String(format: "%.1f", delay))초 뒤")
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
                  self.yaruActionTask == nil,
                  self.petTask == nil
            else {
                return
            }

//            print("[캐릭터 행동]: 무상호작용 중 소극 액션 재생")
            self.playRandomPassiveYaruAction()
        }
    }

    private func cancelPassiveAction() {
        if passiveActionTask != nil {
//            print("[캐릭터 상태]: 예약된 소극 액션 취소")
        }

        passiveActionTask?.cancel()
        passiveActionTask = nil
    }

    private func allowPassiveAction() {
        let changed = !isPassiveActionAllowed
        isPassiveActionAllowed = true

        if changed {
//            print("[캐릭터 플래그]: 소극액션허용 꺼짐 -> 켜짐")
            printStateSnapshot()
        }

        schedulePassiveActionIfNeeded()
    }

    private func disallowPassiveAction() {
        let changed = isPassiveActionAllowed
        isPassiveActionAllowed = false

        if changed {
//            print("[캐릭터 플래그]: 소극액션허용 켜짐 -> 꺼짐")
            printStateSnapshot()
        }

        cancelPassiveAction()
    }

    func beginInteraction(keepsPassiveActionAllowed: Bool = false) {
        let changed = !isInteracting
        isInteracting = true

        if changed {
//            print("[캐릭터 플래그]: 상호작용중 꺼짐 -> 켜짐")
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
//            print("[캐릭터 플래그]: 상호작용중 켜짐 -> 꺼짐")
            printStateSnapshot()
        }
    }

    private func printStateSnapshot() {
//        print(
//            "[캐릭터 상태]: 현재=\(currentState.debugName), 소극액션허용=\(isPassiveActionAllowed.koreanText), 상호작용중=\(isInteracting.koreanText), 터치중인손수=\(activeTouchCount)"
//        )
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
        case .petting:
            "쓰다듬기 반응"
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
