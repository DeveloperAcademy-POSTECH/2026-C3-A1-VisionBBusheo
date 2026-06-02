import SwiftUI
import RealityKit

struct ImmersiveView: View {

    @Environment(AppModel.self) private var appModel
    @State private var sceneCoordinator = RealitySceneCoordinator()
    @State private var controller = CharacterController()

    var body: some View {
        ZStack {
            RealityView { content in
                await sceneCoordinator.setup(
                    content: content,
                    appModel: appModel
                )
            }

            PanelAttachmentView(controller: controller)
                .environment(appModel)
        }
        .onAppear {
            appModel.enterImmersiveExperience()
        }
    }
}

#Preview(immersionStyle: .mixed) {
    ImmersiveView()
        .environment(AppModel())
}
