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
    @State private var islandRoot: Entity?
    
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
            
            islandRoot = islandRootEntity
            
            
            if let controlPanel = attachments.entity(for: "control") {
                let panelWorldPos = SceneConfig.islandPosition + SIMD3<Float>(0.33, 0, 0)
                controlPanel.position = panelWorldPos // 적절한 World 좌표
                content.add(controlPanel)
            }
            
        } update: { content, Attachment in
            islandRoot?.isEnabled = !appModel.isShowingFull
            
        } attachments: {
            Attachment(id: "control") {
                ControlPanelView(sceneCoordinator: sceneCoordinator)
                    .environment(appModel)
            }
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
