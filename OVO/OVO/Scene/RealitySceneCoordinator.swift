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
//    private let characterController = CharacterController()
    private var characterController: CharacterController?
    
    

    func setup(
        content: RealityViewContent,
        appModel: AppModel,
        controller:CharacterController
//        attachments: RealityViewAttachments
        
    ) async {
        self.characterController = controller // 주입받은 controller 저장
        // Hand Tracking 시작
        await handTrackingSystem.start()
        
        
        // named: SceneConfig.immersiveSceneName으로 섬을 불러와 scene(섬)을 return
//        guard let immersiveScene = await loadImmersiveScene() else {
//            return
//        }
//        
//        immersiveScene.position = SceneConfig.orbitCenter // 눈 앞에 뜨게 position 지정
//        content.add(immersiveScene) // 섬을 mixed immersive에 load
//        
        
        

        // 캐릭터 찾기
        // TODO: 지금 scene에 종속적으로 불러오는게 아니니 RCP에 있는 파일(.usdc)을 불러오는 방식으로 새롭게 로직 구현해야 함
//        guard let character = immersiveScene.findEntity(
//            named: SceneConfig.characterEntityName
//        ) else {
//            print("\(SceneConfig.characterEntityName) Entity를 찾지 못했습니다.")
//            print("Reality Composer Pro에서 캐릭터 이름을 확인해주세요.")
//            return
//        } //

        // 캐릭터 컨트롤러와 캐릭터 연결
//        characterController.connect(
//            to: character,
//            content: content,
//            attachments: attachments
//        )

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
//        let subscription = touchSystem.start(
//            content: content,
//            character: character,
//            handMarkers: handMarkers,
//            debugMarker: debugMarker
//        ) { [weak self] event in
//            // 접촉 이벤트와 캐릭터 컨트롤러 연결
//            self?.handleInteractionEvent(event)
//        }

        // 이벤트 구독
//        eventSubscriptions.append(subscription)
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
    


    // 접촉 이벤트 발생 시 캐릭터 컨트롤러에 해당 이벤트 전달
    private func handleInteractionEvent(_ event: CharacterInteractionEvent) {
        switch event {
        case .touchBegan(let hand):
            characterController?.handle(.touchedByHand(hand))

        case .touchEnded(let hand):
            characterController?.handle(.releasedByHand(hand))

        case .openPalmUpDetected(let hand):
            characterController?.handle(.openPalmUpPresented(hand))
        }
    }
    
    // 탭 제스처 캐릭터 컨트롤러로 전달
    func handleTap(on entity: Entity) {
        characterController?.handleTap(on: entity)
    }
}
