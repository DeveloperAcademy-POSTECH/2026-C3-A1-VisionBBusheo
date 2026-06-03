import SwiftUI
import RealityKit
import RealityKitContent

struct ContentView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.openImmersiveSpace) private var openImmersiveSpace
    @Environment(\.dismissImmersiveSpace) private var dismissImmersiveSpace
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
        .onChange(of: appModel.isShowingFull) { _, openFull in
                    Task { @MainActor in
                        appModel.selectedMode = nil

                        // 현재 열린 공간 닫음
                        if appModel.immersiveSpaceState == .open {
                            appModel.immersiveSpaceState = .inTransition
                            await dismissImmersiveSpace()
                        }

                        // 목표 공간 열기 (true: full / false: mixed)
                        let targetID = openFull ? appModel.fullSpaceID : appModel.immersiveSpaceID
                        switch await openImmersiveSpace(id: targetID) {
                            case .opened:
                                // 실제 .open 갱신은 각 공간의 onAppear에서 처리
                                break
                            case .userCancelled, .error:
                                fallthrough
                            @unknown default:
                                // 열기 실패 시, 라벨/상태 정합성 유지
                                appModel.isShowingFull = !openFull
                                appModel.immersiveSpaceState = .closed
                        }
                    }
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

#Preview(windowStyle: .automatic) {
    ContentView()
        .environment(AppModel())
}
