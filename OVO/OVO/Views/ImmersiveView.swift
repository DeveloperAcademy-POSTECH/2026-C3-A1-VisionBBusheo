import SwiftUI
import RealityKit

struct ImmersiveView: View {

    @Environment(AppModel.self) private var appModel
    @State private var sceneCoordinator = RealitySceneCoordinator()

    var body: some View {
        RealityView { content, attachments in
            await sceneCoordinator.setup(
                content: content,
                appModel: appModel,
                attachments: attachments
            )
        } attachments: {
            Attachment(id: "control") {
                ControlPanelView()
                    .environment(appModel)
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
}

#Preview(immersionStyle: .mixed) {
    ImmersiveView()
        .environment(AppModel())
}
