import SwiftUI
import RealityKit

struct ImmersiveView: View {

    @Environment(AppModel.self) private var appModel
    @State private var sceneCoordinator = RealitySceneCoordinator()

    var body: some View {
        RealityView { content in
            await sceneCoordinator.setup(
                content: content,
                appModel: appModel
            )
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
