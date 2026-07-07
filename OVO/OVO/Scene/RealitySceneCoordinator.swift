// 코드 연결부
import SwiftUI
import RealityKit
import RealityKitContent

final class RealitySceneCoordinator {
    
    /// 반복 재생 중 컨트롤러가 교체돼도 gain을 적용할 수 있도록 감싸는 박스
    private final class LoopingAudio {
        var controller: AudioPlaybackController
        var gain: Double
        var isStopped = false
        var pendingWork: DispatchWorkItem? /// 예약된 crossfade 취소용
        init(controller: AudioPlaybackController, gain: Double) {
            self.controller = controller
            self.gain = gain
        }
    }

    private var eventSubscriptions: [EventSubscription] = []

    // 손 위치 제공
    private let handTrackingSystem = HandTrackingSystem()
    // 접촉 이벤트 발생
    private let touchSystem = CharacterTouchSystem()
    // 캐릭터 반응 처리
    private let characterController = CharacterController()
    
    // MARK: - 음향 어떤 모드로 할지
    private enum PositionalMode { case ambient, spatial }
    private let positionalMode: PositionalMode = .spatial
    
    private var bgmLoops: [LoopingAudio] = []
    private var positionalLoops: [LoopingAudio] = []
    private var didSetupSceneAudio = false
    
    func debugPrintCharacterParent() {
        print("character parent:", characterController.rootEntity?.parent?.name ?? "nil")
    }
    
    func debugPrintCharacterState() {
        let root = characterController.rootEntity
        print("root parent:", root?.parent?.name ?? "nil")
        print("root isEnabled:", root?.isEnabled ?? false)
        print("root isEnabledInHierarchy:", root?.isEnabledInHierarchy ?? false)
        print("root position:", root?.position(relativeTo: nil) ?? .zero)
        print("root scale:", root?.scale(relativeTo: nil) ?? .zero)
    }
    
    func setup(
        content: RealityViewContent,
        appModel: AppModel

        
    ) async {
        // 캐릭터 찾기
        guard let character = await loadCharacterEntity() else {
            return
        }

        let ovoRootEntity = Entity()
        ovoRootEntity.name = SceneConfig.ovoRootEntityName
        ovoRootEntity.position = SceneConfig.characterPosition

        let billboardRoot = Entity()
        billboardRoot.name = SceneConfig.billboardRootName

        let motionRoot = Entity()
        motionRoot.name = SceneConfig.motionRootName

        let bobbingPivot = Entity()
        bobbingPivot.name = SceneConfig.bobbingPivotName

        let yaruRoot = Entity()
        yaruRoot.name = SceneConfig.yaruRootName

        content.add(ovoRootEntity)
        ovoRootEntity.addChild(billboardRoot)
        billboardRoot.addChild(motionRoot)
        motionRoot.addChild(bobbingPivot)
        bobbingPivot.addChild(yaruRoot)
        yaruRoot.addChild(character)

        // 캐릭터 컨트롤러와 캐릭터 연결
        characterController.connect(
            to: character,
            rootEntity: ovoRootEntity,
            billboardRoot: billboardRoot,
            motionRoot: motionRoot,
            bobbingPivot: bobbingPivot,
            yaruRoot: yaruRoot
        )
        characterController.soundEffectVolume = appModel.soundEffectVolume

        // bobbing은 매 프레임 사인 곡선으로 구동한다 (손 인터랙션 여부와 무관)
        let bobbingSubscription = content.subscribe(
            to: SceneEvents.Update.self
        ) { [weak self] event in
            self?.characterController.updateBobbing(deltaTime: event.deltaTime)
        }
        eventSubscriptions.append(bobbingSubscription)

        guard appModel.canUseHandInteraction else {
            print("손 추적 권한이 없어 상호작용 시스템을 시작하지 않습니다.")
            return
        }
        // Hand Tracking 시작
        await handTrackingSystem.start()

        // 핸드 트래커와 연결 후 마커 배치
        let handMarkers = handTrackingSystem.makeHandMarkers()

        for anchor in handMarkers.left.allAnchors + handMarkers.right.allAnchors {
            content.add(anchor)
        }

        // 디버그 마커가 존재할 경우 배치
        let debugMarker: ModelEntity?

        if SceneConfig.shouldShowDebugMarkers {
            let marker = DebugMarkerFactory.makeTouchDebugMarker()
            content.add(marker)
            debugMarker = marker
        } else {
            debugMarker = nil
        }
        
        let poseDebugMarkers: PoseDebugMarkers?

        if SceneConfig.shouldShowPoseDebugMarkers {
            let markers = DebugMarkerFactory.makePoseDebugMarkers()

            content.add(markers.left.palmCenter)
            content.add(markers.left.palmNormalEnd)
            content.add(markers.right.palmCenter)
            content.add(markers.right.palmNormalEnd)

            poseDebugMarkers = markers
        } else {
            poseDebugMarkers = nil
        }
        
        handTrackingSystem.startPalmDetection(
            poseDebugMarkers: poseDebugMarkers
        ) { [weak self] event in
            self?.handleInteractionEvent(event)
        }

        // CharacterTouchSystem이 접촉 이벤트를 발생시키면 Coordinator를 통해 처리
        let subscription = touchSystem.start(
            content: content,
            character: character,
            handMarkers: handMarkers,
            debugMarker: debugMarker,
            // 손별 터치를 계산시마다, 손의 터치를 막아야 하는지는 CharacterController에 확인
            // 약한 참조로 메모리 순환 참조 방지
            isTouchDisabled: { [weak self] hand in
                self?.characterController.isTouchDisabled(for: hand) ?? false
            },
            // 쓰다듬기 반응 중(종료 유예 포함)에는 터치(찌르기) 판정 자체를 막는다
            isPokeSuppressed: { [weak self] in
                self?.characterController.isPokeSuppressed() ?? false
            },
            // 손-표면 최소 거리로 bobbing 진폭을 조절한다
            onHandProximity: { [weak self] minSurfaceDistance in
                self?.characterController.updateHandProximity(
                    minSurfaceDistance: minSurfaceDistance
                )
            }
        ) { [weak self] event in
            // 접촉 이벤트와 캐릭터 컨트롤러 연결
            self?.handleInteractionEvent(event)
        }

        // 이벤트 구독
        eventSubscriptions.append(subscription)
    }
    
    // ovo.usdc 불러오는 부분
    func loadCharacterEntity() async -> Entity? {
        do {
            let character = try await Entity(
                named: SceneConfig.characterEntityName,
                in: realityKitContentBundle
            )

            character.name = SceneConfig.characterEntityName
            character.position = .zero
            character.scale = SceneConfig.characterScale

            print("캐릭터 로드 성공:", character.name)
            print("children count:", character.children.count)

            return character

        } catch {
            print("\(SceneConfig.characterEntityName).usdc 캐릭터를 불러오지 못했습니다.")
            print(error)
            return nil
        }
    }


    // 접촉 이벤트 발생 시 캐릭터 컨트롤러에 해당 이벤트 전달
    private func handleInteractionEvent(_ event: CharacterInteractionEvent) {
        switch event {
        case .touchBegan(let hand):
            guard !characterController.isTouchDisabled(for: hand) else {
                print("제스처를 취한 손의 touchBegan 무시:", hand.displayName)
                return
            }
            
            characterController.handle(.touchedByHand(hand))

        case .touchEnded(let hand):
            guard !characterController.isTouchDisabled(for: hand) else {
                print("제스처를 취한 손의 touchBegan 무시:", hand.displayName)
                return
            }
            
            characterController.handle(.releasedByHand(hand))
            
        case .pettingDetected(let hand, let intensity):
            guard !characterController.isTouchDisabled(for: hand) else {
                print("제스처를 취한 손의 pettingDetected 무시:", hand.displayName)
                return
            }

            characterController.handle(
                .pettedByHand(
                    hand: hand,
                    intensity: intensity
                )
            )
            
        case .pettingEnded(let hand):
            characterController.handle(
                .pettingEnded(hand: hand)
            )

        // 커스텀 제스처의 경우 손바닥 위치 제공
        case .openPalmUpDetected(let hand, let palmPosition):
            characterController.handle(
                .openPalmUpPresented(
                    hand,
                    palmPosition: palmPosition
                )
            )

        case .openPalmUpUpdated(let hand, let palmPosition):
            characterController.handle(
                .openPalmUpUpdated(
                    hand,
                    palmPosition: palmPosition
                )
            )

        case .openPalmUpEnded(let hand):
            characterController.handle(
                .openPalmUpEnded(hand)
            )
        }
    }

    func playGlide(by offset: SIMD3<Float>) {
        guard let rootEntity = characterController.rootEntity else {
            print("RealitySceneCoordinator: rootEntity가 아직 연결되지 않았습니다.")
            return
        }

        let currentPosition = rootEntity.position(relativeTo: nil)
        characterController.playGlideAnimation(to: currentPosition + offset)
    }

    func resetCharacterPosition() {
        characterController.resetPosition()
    }

    func playPetAnimation() {
        characterController.playPetAnimation()
    }

    func beginPettingForDebug() {
        characterController.handle(
            .pettedByHand(
                hand: .right,
                intensity: 1
            )
        )
    }

    func endPettingForDebug() {
        characterController.handle(.pettingEnded(hand: .right))
    }

    
    // MARK: - Sound
    func setSoundEffectVolume(_ volume: Double) {
        characterController.soundEffectVolume = volume
    }
    
    func setupSceneAudio(in fullSceneRoot: Entity, appModel: AppModel) {
        guard !didSetupSceneAudio else { return }
        didSetupSceneAudio = true
        
        
        
        
    func dump(_ e: Entity, _ depth: Int = 0) {
        print(String(repeating: "  ", count: depth) + "- \(e.name)")
        for c in e.children { dump(c, depth + 1) }
    }
//        print("===== full 씬 트리 =====")
//        dump(fullSceneRoot)
//        print("=======================")
        
    
        let channelGain = Self.linearToDecibel(appModel.backgroundVolume / 100)
        let ambientGain = Self.linearToDecibel(appModel.positionalVolume / 100)

        let channelTargets: [(String, String, Double)] = [
            ("Origin",  SceneConfig.backGroundSound, 31.0),
            ("Origin2", SceneConfig.natureSound, 83.0),
        ]
        let ambientTargets = [
            ("PositionalAudio",  SceneConfig.creature1),
            ("PositionalAudio2", SceneConfig.creatrue2),
        ]

        for (name, key, dur) in channelTargets {
            if let loop = playLoopingCrossfade(name, key: key, in: fullSceneRoot, gain: channelGain, duration: dur, crossfade: 2.0, startDelay: 1.0) {
                bgmLoops.append(loop)
            }
        }
        for (name, key) in ambientTargets {
            if let loop = playLooping(name, key: key, in: fullSceneRoot, gain: ambientGain, gapRange: 4...9) {
                positionalLoops.append(loop)
            }
        }
    }
    
    // MARK: - Crossfade (BGM 전용)
        private func playLoopingCrossfade(_ entityName: String, key: String, in root: Entity, gain: Double,
                                          duration: Double, crossfade: Double = 2.0, startDelay: Double = 0) -> LoopingAudio? {
            guard let entity = root.findEntity(named: entityName) else { return nil }
            guard let library = entity.components[AudioLibraryComponent.self] else { return nil }
            guard let resource = library.resources[key] else { return nil }

            let controller = entity.prepareAudio(resource)
            controller.gain = -60                      // 무음에서 시작
            let loop = LoopingAudio(controller: controller, gain: gain)

            // 첫 재생 + crossfade 예약을 지연 실행하도록 묶음
            let startWork = DispatchWorkItem { [weak self, weak entity] in
                guard let self, let entity, !loop.isStopped else { return }
                controller.play()
                controller.fade(to: gain, duration: crossfade)
                self.scheduleCrossfade(loop, resource: resource, on: entity,
                                       label: "\(entityName)/\(key)",
                                       duration: duration, crossfade: crossfade)
                print("[Audio] crossfade 재생 시작: \(entityName) / \(key)")
            }

            if startDelay > 0 {
                loop.pendingWork = startWork                          // stop 시 취소 가능하게
                DispatchQueue.main.asyncAfter(deadline: .now() + startDelay, execute: startWork)
            } else {
                startWork.perform()
            }

            return loop
        }

    
        /// 곡이 끝나기 (crossfade)초 전에 다음 곡을 미리 시작해 두 컨트롤러를 겹침
        private func scheduleCrossfade(_ loop: LoopingAudio, resource: AudioResource,
                                       on entity: Entity, label: String, duration: Double, crossfade: Double) {
            let total = duration
            guard total > crossfade else { return }
            let fireAfter = total - crossfade

            let work = DispatchWorkItem { [weak self, weak entity] in
                guard let self, let entity, !loop.isStopped else { return }

                // 1) 현재 곡 fade out 후 정지
                let outgoing = loop.controller
                outgoing.fade(to: -60, duration: crossfade)
                DispatchQueue.main.asyncAfter(deadline: .now() + crossfade) { [weak outgoing] in
                    outgoing?.stop()
                }

                // 2) 다음 곡을 무음에서 시작해 fade in (동시에 겹침)
                let next = entity.prepareAudio(resource)
                next.gain = -60
                loop.controller = next               // 박스가 새 컨트롤러를 가리킴
                next.play()
                next.fade(to: loop.gain, duration: crossfade)

                // 3) 다음 crossfade 재귀 예약
                self.scheduleCrossfade(loop, resource: resource, on: entity,
                                       label: label, duration: duration, crossfade: crossfade)
            }

            loop.pendingWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + fireAfter, execute: work)
        }
    
    
    
    private func playLooping(_ entityName: String, key: String,
                             in root: Entity, gain: Double, gapRange: ClosedRange<Double> = 0...0) -> LoopingAudio? {
        guard let entity = root.findEntity(named: entityName) else {
            print("[Audio] 엔티티 못찾음: \(entityName)"); return nil
        }
        guard let library = entity.components[AudioLibraryComponent.self] else {
            print("[Audio] 라이브러리 없음: \(entityName)"); return nil
        }
        guard let resource = library.resources[key] else {
            print("[Audio] 키 없음: \(key) / 가능 키: \(Array(library.resources.keys))")
            return nil
        }

        let controller = entity.prepareAudio(resource)
        controller.gain = -60                              // 무음에서 시작
        let loop = LoopingAudio(controller: controller, gain: gain)

        scheduleRepeat(loop, resource: resource, on: entity, label: "\(entityName)/\(key)", gapRange: gapRange)

        controller.play()
        controller.fade(to: gain, duration: 0.8)           // 서서히 목표 볼륨까지
        print("[Audio] 재생 시작(fade in): \(entityName) / \(key)")
        return loop
        
    }
    
    
    /// 컨트롤러 완료 시 새 컨트롤러로 다시 재생하고 박스를 갱신
    private func scheduleRepeat(_ loop: LoopingAudio, resource: AudioResource,
                                on entity: Entity, label: String, gapRange: ClosedRange<Double> = 0...0) {
        loop.controller.completionHandler = { [weak self, weak entity] in
            guard let self, let entity else { return }
            guard !loop.isStopped else { return }

            let next = entity.prepareAudio(resource)
            next.gain = loop.gain          /// 현재 볼륨 유지
            loop.controller = next         /// 박스가 새 컨트롤러를 가리킴
            self.scheduleRepeat(loop, resource: resource, on: entity, label: label, gapRange: gapRange)
            
            // 다음 재생까지 간격을 둠(랜덤이면 더 자연스러움)
            let gap = Double.random(in: gapRange)
            if gap > 0 {
                DispatchQueue.main.asyncAfter(deadline: .now() + gap) {
                    guard !loop.isStopped else { return }   // 지연 중 stop되면 재생 취소
                    next.play()
                }
            } else {
                next.play()
            }
        }
    }
    
    func stopSceneAudio() {
        let fadeDuration = 0.8

        for loop in bgmLoops + positionalLoops {
            loop.isStopped = true
            loop.pendingWork?.cancel()
            loop.pendingWork = nil
            loop.controller.completionHandler = nil       /// 반복 끊기
            loop.controller.fade(to: -60, duration: fadeDuration)  /// 서서히 무음으로
        }

        /// 페이드가 끝난 뒤 정지 + 정리
        let bgm = bgmLoops
        let positional = positionalLoops
        DispatchQueue.main.asyncAfter(deadline: .now() + fadeDuration) {
            for loop in bgm + positional { loop.controller.stop() }
        }

        bgmLoops.removeAll()
        positionalLoops.removeAll()
        didSetupSceneAudio = false
    }
    
    func setBackgroundMusicVolume(_ volume: Double) {
        let gain = Self.linearToDecibel(volume / 100)
        for loop in bgmLoops {
            loop.gain = gain               // 다음 반복에도 유지되도록 저장
            loop.controller.gain = gain    // 현재 재생 중인 것에 즉시 적용
        }
    }

    func setPositionalVolume(_ volume: Double) {
        let gain = Self.linearToDecibel(volume / 100)
        for loop in positionalLoops {
            loop.gain = gain
            loop.controller.gain = gain
        }
    }
    
    /// 선형 볼륨(0~1)을 데시벨 gain으로 변환. 0이면 사실상 무음(-60dB).
    private static func linearToDecibel(_ linear: Double) -> Double {
        guard linear > 0 else { return -60 }
        return max(-60, 20 * log10(linear))
    }

    
    
    // MARK: - for Debugging
    func playImmersionTransitionSound(isShowingFull: Bool) {
        characterController.playImmersionTransitionSound(isShowingFull: isShowingFull)
    }

    func setAltTouchSoundEnabled(_ isEnabled: Bool) {
        characterController.isAltTouchSoundEnabled = isEnabled
    }

    func beginTouchForDebug() {
        characterController.handle(.touchedByHand(.right))
    }

    func endTouchForDebug() {
        characterController.handle(.releasedByHand(.right))
    }

    func playTouchAnimationForDebug(_ action: YaruAction?) {
        characterController.playTouchAnimation(action: action)
    }

    func playYaruActionForDebug(_ action: YaruAction?) {
        if let action {
            characterController.playYaruAction(action)
        } else {
            let selector = YaruActionSelector()
            let action = selector.select(mode: .random, touchCount: Int.random(in: 0...1000))
            characterController.playYaruAction(action)
        }
    }

    func playRandomPassiveYaruActionForDebug() {
        characterController.playRandomPassiveYaruAction()
    }

    func releaseTouchAnimationForDebug() {
        characterController.releaseTouchAnimation()
    }
}
