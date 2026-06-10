import SwiftUI
import RealityKit
import RealityKitContent

struct ContentView: View {
    @Environment(AppModel.self) private var appModel
    
    var body: some View {
        Group {
            // 앱 단계에 따라 화면을 분기처리
            switch appModel.appPhase {
            case .splash:
                SplashView {
                    appModel.finishSplash()
                }
                
            case .permissionOnboarding:
                AppGlassCard {
                    PermissionOnboardingView()
                }
                
            case .tutorial:
                AppGlassCard {
                    TutorialView {
                        appModel.finishTutorial()
                    }
                }
                
            case .readyToEnterImmersive, .immersive:
                AppGlassCard {
                    ImmersiveEntryView()
                }
            }
        }
        .padding()
        .onAppear {
            appModel.resetIntroFlowForDemo()
        }
    }
}

private struct AppGlassCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .frame(width: 600, height: 600)
            .glassBackgroundEffect()
    }
}
