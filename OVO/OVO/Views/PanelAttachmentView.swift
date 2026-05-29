//
//  PanelAttachmentView.swift
//  OVO
//
//  Created by Saerom on 5/29/26.
//

import SwiftUI
import RealityKit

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
