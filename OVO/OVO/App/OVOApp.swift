import SwiftUI

@main
struct OVOApp: App {

    @State private var appModel = AppModel()

    var body: some Scene {
        WindowGroup(id: appModel.splashWindowID) {
            SplashView()
                .environment(appModel)
        }
        .windowStyle(.plain)
        .persistentSystemOverlays(.hidden)
        .defaultSize(width: 600, height: 600)
        .restorationBehavior(.disabled)
        
        WindowGroup(id: appModel.mainWindowID) {
            ContentView()
                .environment(appModel)
        }
        .persistentSystemOverlays(.hidden)
        .windowResizability(.contentSize)
        .restorationBehavior(.disabled)
        .defaultLaunchBehavior(.suppressed)
        
        WindowGroup(id: appModel.permissionNoticeWindowID) {
            PermissionNoticeView()
                .environment(appModel)
        }
        .defaultSize(width: 600, height: 600)
        .restorationBehavior(.disabled)
        .defaultLaunchBehavior(.suppressed)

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
        .immersionStyle(selection: styleBinding, in: .mixed, .full)
     }
    
    private var styleBinding: Binding<ImmersionStyle> {
        Binding<ImmersionStyle>(
            get: { appModel.isShowingFull ? .full : .mixed },
            set: { newStyle in
                appModel.isShowingFull = (newStyle is FullImmersionStyle)
            }
        )
    }
}
