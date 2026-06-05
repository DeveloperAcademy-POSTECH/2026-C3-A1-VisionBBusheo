// 코드 연결부

import SwiftUI
import RealityKit
import RealityKitContent

final class RealitySceneCoordinator { // 연결해주려는

    private var eventSubscriptions: [EventSubscription] = []

    // 손 위치 제공
    private let handTrackingSystem = HandTrackingSystem()
    // 접촉 이벤트 발생
    private let touchSystem = CharacterTouchSystem()
    // 캐릭터 반응 처리
    private let characterController = CharacterController()
    

    func setup(
        content: RealityViewContent,
        appModel: AppModel
//        attachments: RealityViewAttachments
        
    ) async {
        // named: SceneConfig.immersiveSceneName으로 섬을 불러와 scene(섬)을 return
//        guard let immersiveScene = await loadImmersiveScene() else {
//            return
//        }
//        
//        immersiveScene.position = SceneConfig.orbitCenter // 눈 앞에 뜨게 position 지정
//        content.add(immersiveScene) // 섬을 mixed immersive에 load
//
        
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
        
        guard appModel.canUseHandInteraction else {
            print("손 추적 권한이 없어 상호작용 시스템을 시작하지 않습니다.")
            return
        }
        // Hand Tracking 시작
        await handTrackingSystem.start()

        // 핸드 트래커와 연결 후 마커 배치
        let handMarkers = handTrackingSystem.makeHandMarkers()

        content.add(handMarkers.left.anchor)
        content.add(handMarkers.right.anchor)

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
        ) { [weak self] side, palmPosition in
            self?.handleInteractionEvent(
                .openPalmUpDetected(
                    hand: side,
                    palmPosition: palmPosition
                )
            )
        }

        // CharacterTouchSystem이 접촉 이벤트를 발생시키면 Coordinator를 통해 처리
        let subscription = touchSystem.start(
            content: content,
            character: character,
            handMarkers: handMarkers,
            debugMarker: debugMarker
        ) { [weak self] event in
            // 접촉 이벤트와 캐릭터 컨트롤러 연결
            self?.handleInteractionEvent(event)
        }

        // 이벤트 구독
        eventSubscriptions.append(subscription)
    }
    
    
    // mixed.usda 불러오는 부분
    func loadImmersiveScene() async -> Entity? {
        guard let scene = try? await Entity(
            named: SceneConfig.immersiveSceneName,
            in: realityKitContentBundle
        ) else {
            print("\(SceneConfig.immersiveSceneName) 씬을 불러오지 못했습니다.")
            return nil
        }
        
        return scene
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
            // TODO: 손 펼침 제스처 중인 손만 touch 이벤트를 막는 손별 gesture priority gate 추가.
            // 왼손 제스처 중에는 왼손 touch만 무시하고, 오른손 touch는 계속 허용해야 함.
            characterController.handle(.touchedByHand(hand))

        case .touchEnded(let hand):
            characterController.handle(.releasedByHand(hand))

        // 커스텀 제스처의 경우 손바닥 위치 제공
        case .openPalmUpDetected(let hand, let palmPosition):
            characterController.handle(
                .openPalmUpPresented(
                    hand,
                    palmPosition: palmPosition
                )
            )
        }
    }
    
    // 탭 제스처 캐릭터 컨트롤러로 전달
    func handleTap(on entity: Entity) {
        characterController.handleTap(on: entity)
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

    func setTouchAnimationVariant(_ variant: TouchAnimationVariant) {
        characterController.selectedTouchAnimationVariant = variant
    }

    func setSoundEffectVolume(_ volume: Double) {
        characterController.soundEffectVolume = volume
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

    func releaseTouchAnimationForDebug() {
        characterController.releaseTouchAnimation()
    }
}
