import SwiftUI

@main
struct OVOApp: App {

    @State private var appModel = AppModel()
    @State private var fullImmersionStyle: ImmersionStyle = .full

    var body: some Scene {
        WindowGroup(id: appModel.splashWindowID) {
            SplashView()
                .environment(appModel)
        }
        .windowStyle(.plain)
        .persistentSystemOverlays(.hidden)
        .defaultSize(width: 700, height: 420)
        
        WindowGroup(id: appModel.mainWindowID) {
            ContentView()
                .environment(appModel)
                .frame(width: 600, height: 600)
        }
        .persistentSystemOverlays(.hidden)
        .windowResizability(.contentSize)

        ImmersiveSpace(id: appModel.immersiveSpaceID) {
            ImmersiveView()
                .environment(appModel)
                .onAppear {
                    appModel.immersiveSpaceState = .open
                }
                .onDisappear {
                    if appModel.immersiveSpaceState != .inTransition { // 공간 전환
                        appModel.immersiveSpaceState = .closed
                    }
                    
                    if appModel.appPhase == .immersive {
                        appModel.leaveImmersiveExperience()
                    }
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
                appModel.enterImmersiveExperience()
            }
            .onDisappear {
                appModel.selectedMode = nil
                
                if appModel.immersiveSpaceState != .inTransition { // 공간 전환
                    appModel.immersiveSpaceState = .closed
                }
                
                if appModel.appPhase == .immersive {
                    appModel.leaveImmersiveExperience()
                }
            }
        }
        .immersionStyle(selection: $fullImmersionStyle, in: .full)
     }
}
