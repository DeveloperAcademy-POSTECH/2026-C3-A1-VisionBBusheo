import SwiftUI
import RealityKit

struct ImmersiveView: View {

    @Environment(AppModel.self) private var appModel
    @State private var sceneCoordinator = RealitySceneCoordinator()
    @State private var controller = CharacterController()

    var body: some View {
        PanelAttachmentView(controller: controller)
            .environment(appModel)
    } 
}

#Preview(immersionStyle: .mixed) {
    ImmersiveView()
        .environment(AppModel())
}

