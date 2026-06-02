//
//  PanelAttachmentView.swift
//  OVO
//
//  Created by Saerom on 5/29/26.
//

import SwiftUI
import RealityKit

struct PanelAttachmentView: View {
    @State private var sceneCoordinator = RealitySceneCoordinator() // 지우기

    let controller: CharacterController // 불러오는 방식 수정

    @Environment(AppModel.self) private var appmodel
    var body: some View {
        RealityView { content, attachments in
            guard let immersiveScene = await sceneCoordinator.loadImmersiveScene() else {
                return
            }
            
            immersiveScene.position = SceneConfig.islandPosition
            content.add(immersiveScene)
            
            if let controlPanel = attachments.entity(for: "control") {
                controlPanel.position = [0.33, 0, 0]
                    immersiveScene.addChild(controlPanel)
//                controlPanel.components.set(billboard)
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
