import SwiftUI
import RealityKit
import RealityKitContent

struct ContentView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow
    
    var body: some View {
        Group {
            // 앱 단계에 따라 화면을 분기처리
            switch appModel.appPhase {
            case .splash:
                SplashFallbackLauncher()
                
            case .permissionOnboarding:
                PermissionOnboardingView()
                
            case .tutorial:
                TutorialView {
                    appModel.finishTutorial()
                }
                
            case .readyToEnterImmersive, .immersive:
                ImmersiveEntryView()
            }
        }
        .padding()
        .onChange(of: appModel.isShowingFull) { _, isFull in
            if isFull {
                dismissWindow(id: appModel.mainWindowID)
            } else {
                openWindow(id: appModel.mainWindowID)
            }
        }
    }
    
    struct SplashFallbackLauncher: View {
        @Environment(AppModel.self) private var appModel
        @Environment(\.openWindow) private var openWindow
        @Environment(\.dismissWindow) private var dismissWindow
        
        @State private var didStart = false
        
        var body: some View {
            Color.clear
                .task {
                    guard !didStart else { return }
                    didStart = true
                    
                    openWindow(id: appModel.splashWindowID)
                    
                    try? await Task.sleep(for: .milliseconds(100))
                    
                    dismissWindow(id: appModel.mainWindowID)
                }
        }
    }
    
    //#Preview(windowStyle: .automatic) {
    //    ContentView()
    //        .environment(AppModel())
    //}
}
