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
                ProgressView()
                    .task {
                        print("⚠️ Main window opened while appPhase is splash. Routing again.")
                        appModel.routeAfterSplash()
                    }
                
            case .permissionOnboarding:
                PermissionOnboardingView()
                    .onAppear {
                        print("🟣 ContentView: PermissionOnboardingView")
                    }
                
            case .tutorial:
                TutorialView {
                    appModel.finishTutorial()
                }
                .onAppear {
                    print("🟣 ContentView: TutorialView")
                }
                
            case .readyToEnterImmersive, .immersive:
                ImmersiveEntryView()
                    .onAppear {
                        print("🟣 ContentView: ImmersiveEntryView")
                    }
            }
        }
        .padding()
    }
}
