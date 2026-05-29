// 코드 연결부

import SwiftUI
import RealityKit
import RealityKitContent

final class RealitySceneCoordinator {

    private var eventSubscriptions: [EventSubscription] = []

    // 손 위치 제공
    private let handTrackingSystem = HandTrackingSystem()
    // 접촉 이벤트 발생
    private let touchSystem = CharacterTouchSystem()
    // 캐릭터 반응 처리
    private let characterController = CharacterController()

    func setup(
        content: RealityViewContent,
        appModel: AppModel,
        attachments: RealityViewAttachments
        
    ) async {
        // Hand Tracking 시작
        await handTrackingSystem.start()

        guard let immersiveScene = await loadImmersiveScene() else {
            return
        }

        content.add(immersiveScene)

        // 캐릭터 찾기
        guard let character = immersiveScene.findEntity(
            named: SceneConfig.characterEntityName
        ) else {
            print("\(SceneConfig.characterEntityName) Entity를 찾지 못했습니다.")
            print("Reality Composer Pro에서 캐릭터 이름을 확인해주세요.")
            return
        }

        // 캐릭터 컨트롤러와 캐릭터 연결
        characterController.connect(
            to: character,
            content: content,
            attachments: attachments
        )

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

    private func loadImmersiveScene() async -> Entity? {
        guard let scene = try? await Entity(
            named: SceneConfig.immersiveSceneName,
            in: realityKitContentBundle
        ) else {
            print("\(SceneConfig.immersiveSceneName) 씬을 불러오지 못했습니다.")
            return nil
        }
        
        return scene
    }
    


    // 접촉 이벤트 발생 시 캐릭터 컨트롤러에 해당 이벤트 전달
    private func handleInteractionEvent(_ event: CharacterInteractionEvent) {
        switch event {
        case .touchBegan(let hand):
            characterController.handle(.touchedByHand(hand))

        case .touchEnded(let hand):
            characterController.handle(.releasedByHand(hand))

        case .openPalmUpDetected(let hand):
            characterController.handle(.openPalmUpPresented(hand))
        }
    }
    
    // 탭 제스처 캐릭터 컨트롤러로 전달
    func handleTap(on entity: Entity) {
        characterController.handleTap(on: entity)
    }
}
