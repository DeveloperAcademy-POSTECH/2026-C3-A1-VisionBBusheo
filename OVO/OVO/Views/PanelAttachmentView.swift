//
//  PanelAttachmentView.swift
//  OVO
//
//  Created by Saerom on 5/29/26.
//

import SwiftUI
import RealityKit

// MARK: - 섬에 버튼 붙여야 함 -> 지금은 box에 붙임
struct PanelAttachmentView: View {
    @State private var sceneCoordinator = RealitySceneCoordinator()

    let controller: CharacterController
//    let character: Entity
    
//    guard let immersiveScene = await loadImmersiveScene() else {
//        return
//    }
//    
//    immersiveScene.position = SceneConfig.orbitCenter // 눈 앞에 뜨게 position 지정
//    content.add(immersiveScene) // 섬을 mixed immersive에 load

    @Environment(AppModel.self) private var appmodel
    var body: some View {
        RealityView { content, attachments in
            guard let immersiveScene = await sceneCoordinator.loadImmersiveScene() else {
                return
            }
            
            immersiveScene.position = SceneConfig.islandPosition
            content.add(immersiveScene)
            
            controller.connect(
//                to: character,
                content: content,
                attachments: attachments
            )
            
            if let controlPanel = attachments.entity(for: "control") {
                controlPanel.position = [0.33, 0, 0]
                    immersiveScene.addChild(controlPanel)
                }
        } attachments: {
            Attachment(id: "control") {
                ControlPanelView()
                    .environment(appmodel)
            }
        }
        .gesture(
            SpatialTapGesture()
                .targetedToAnyEntity()
                .onEnded { event in
                    controller.handleTap(on: event.entity)
                }
        )
    }
}

//#Preview {
//    PanelAttachmentView()
//}
