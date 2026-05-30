import SwiftUI

@main
struct OVOApp: App {

    @State private var appModel = AppModel()
    @State private var fullImmersionStyle: ImmersionStyle = .full

    var body: some Scene {
        WindowGroup(id: "main") {
            ContentView()
                .environment(appModel)
        }

        ImmersiveSpace(id: appModel.immersiveSpaceID) {
            ImmersiveView()
                .environment(appModel)
                .onAppear {
                    appModel.immersiveSpaceState = .open
                }
                .onDisappear {
                    appModel.immersiveSpaceState = .closed
                }
        }
        .immersionStyle(selection: .constant(.mixed), in: .mixed)
        
        ImmersiveSpace(id: appModel.fullSpaceID) {
                ZStack {
                    FullyImmersiveView()
                        .environment(appModel)
                }
                .onAppear {
                    appModel.immersiveSpaceState = .open
                }
                .onDisappear {
                    appModel.immersiveSpaceState = .closed
                    appModel.selectedMode = nil
                }
            }
            .immersionStyle(selection: $fullImmersionStyle, in: .full)
     }
}
