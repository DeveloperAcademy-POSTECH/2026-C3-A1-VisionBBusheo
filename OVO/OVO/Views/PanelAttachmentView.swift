//
//  PanelAttachmentView.swift
//  OVO
//
//  Created by Saerom on 5/29/26.
//

import SwiftUI
import RealityKit

struct PanelAttachmentView: View {
    let sceneCoordinator: RealitySceneCoordinator

    @Environment(AppModel.self) private var appmodel
    var body: some View {
        RealityView { content, attachments in
            guard let immersiveScene = await sceneCoordinator.loadImmersiveScene() else {
                return
            }

            let islandRootEntity = Entity()
            islandRootEntity.name = SceneConfig.islandRootEntityName
            islandRootEntity.position = SceneConfig.islandPosition

            var billboard = BillboardComponent()
            billboard.blendFactor = 0.5
            islandRootEntity.components.set(billboard)

            content.add(islandRootEntity)
            islandRootEntity.addChild(immersiveScene)
            startIslandBobbing(on: immersiveScene)
            
            if let controlPanel = attachments.entity(for: "control") {
                controlPanel.position = [0.33, 0, 0]
                islandRootEntity.addChild(controlPanel)
            }
            
        } attachments: {
            Attachment(id: "control") {
                ControlPanelView(sceneCoordinator: sceneCoordinator)
                    .environment(appmodel)
            }
        }
        .gesture(
            SpatialTapGesture()
                .targetedToAnyEntity()
                .onEnded { event in
                    sceneCoordinator.handleTap(on: event.entity)
                }
        )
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
