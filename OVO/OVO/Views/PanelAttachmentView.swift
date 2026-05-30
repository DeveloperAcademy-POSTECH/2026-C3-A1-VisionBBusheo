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

    let controller: CharacterController
    let character: Entity

    @Environment(AppModel.self) private var appmodel
    var body: some View {
        RealityView { content, attachments in
            controller.connect(
                to: character,
                content: content,
                attachments: attachments
            )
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
