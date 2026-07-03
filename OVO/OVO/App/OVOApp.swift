import SwiftUI

@main
struct OVOApp: App {

    @State private var appModel = AppModel()

    var body: some Scene {
        WindowGroup(id: appModel.mainWindowID) {
            ContentView()
                .environment(appModel)
        }
        .windowStyle(.plain)
        .windowResizability(.contentSize)
        .restorationBehavior(.disabled)
        
        ImmersiveSpace(id: appModel.immersiveSpaceID) {
            ImmersiveView()
                .environment(appModel)
                .onAppear {
                    appModel.immersiveSpaceState = .open
                }
                .onDisappear {
                    appModel.immersiveSpaceState = .closed
                    
                    if appModel.appPhase == .immersive {
                        appModel.leaveImmersiveExperience()
                    }
                }
        }
        .immersionStyle(selection: styleBinding, in: .mixed, .progressive(0.0...1.0), .full)
     }
    
    private var styleBinding: Binding<ImmersionStyle> {
        Binding<ImmersionStyle>(
            get: { appModel.immersionStyle },
            set: { newStyle in
                // Digital Crown으로 조작할 때 역방향 동기화
                if newStyle is FullImmersionStyle {
                    appModel.immersionLevel = .full
                } else if newStyle is MixedImmersionStyle {
                    appModel.immersionLevel = .mixed
                } else {
                    appModel.immersionLevel = .progressive
                }
            }
        )
    }
}
