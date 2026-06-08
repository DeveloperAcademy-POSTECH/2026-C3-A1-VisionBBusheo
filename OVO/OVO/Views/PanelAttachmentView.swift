//
//  PanelAttachmentView.swift
//  OVO
//
//  Created by Saerom on 5/29/26.
//

import SwiftUI
import RealityKit

struct PanelAttachmentView: View {
    @Environment(AppModel.self) private var appModel
    let sceneCoordinator: RealitySceneCoordinator
    @State private var islandScene: Entity?
    
    /// isShowingFull에 따라 버튼의 위치를 다르게 띄우기 위해서
    @State private var controlPanelEntity: Entity?
    private let mixedPanelPos = SceneConfig.islandPosition + SIMD3<Float>(0.6, 0, 0)
    private let fullPanelPos = SIMD3<Float>(1.52, 0.70, -3.20)

    
    var body: some View {
        RealityView { content, attachments in
            guard let immersiveScene = await sceneCoordinator.loadImmersiveScene() else { return }
            
            // mixed
            let islandRootEntity = Entity()
            islandRootEntity.name = SceneConfig.islandRootEntityName
            islandRootEntity.position = SceneConfig.islandPosition

            var billboard = BillboardComponent()
            billboard.blendFactor = 0.5
            islandRootEntity.components.set(billboard)

            content.add(islandRootEntity)
            islandRootEntity.addChild(immersiveScene)
            startIslandBobbing(on: immersiveScene)
            
            islandScene = immersiveScene // 빈 entity가 아니라 실제 보이는 모델을 저장하고
            immersiveScene.isEnabled = !appModel.isShowingFull // immersiveScene을 직접 숨김
            
            
            if let controlPanel = attachments.entity(for: "control") {
                controlPanelEntity = controlPanel
                
                let panelWorldPos = SceneConfig.islandPosition + SIMD3<Float>(0.6, 0, 0)
                controlPanel.position = panelWorldPos // 적절한 World 좌표
                controlPanel.position = appModel.isShowingFull ? fullPanelPos : mixedPanelPos
                content.add(controlPanel)
            }
        }
        attachments: {
            Attachment(id: "control") {
                ControlPanelView(sceneCoordinator: sceneCoordinator)
                    .environment(appModel)
            }
        } // attachments
        
        .onChange(of: appModel.isShowingFull) { _, isFull in
            // 실제 섬 모델에 직접 isEnabled 적용
            islandScene?.isEnabled = !isFull
            controlPanelEntity?.position = isFull ? fullPanelPos : mixedPanelPos
        }
    }

    private func startIslandBobbing(on island: Entity) {
        var bobbingAnimation = FromToByAnimation<Transform>(
            name: "islandBobbing",
            from: .init(
                scale: island.scale,
                rotation: island.transform.rotation,
                translation: [
                    0,
                    -SceneConfig.islandBobbingAmplitude,
                    0
                ]
            ),
            to: .init(
                scale: island.scale,
                rotation: island.transform.rotation,
                translation: [
                    0,
                    SceneConfig.islandBobbingAmplitude,
                    0
                ]
            ),
            duration: SceneConfig.islandBobbingDuration,
            timing: .easeInOut,
            bindTarget: .transform
        )

        bobbingAnimation.repeatMode = .autoReverse

        guard let resource = try? AnimationResource.generate(with: bobbingAnimation) else {
            print("PanelAttachmentView: island bobbing animation resource 생성 실패")
            return
        }

        island.playAnimation(resource.repeat())
    }
}

//#Preview {
//    PanelAttachmentView()
//}
