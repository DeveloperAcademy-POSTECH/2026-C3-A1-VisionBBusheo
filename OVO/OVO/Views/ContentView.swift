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
                    SplashPlaceholderView()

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

// 임시 Splash 화면.
// TODO: 실제 SplashView를 만들면 ContentView의 .splash 분기에서 이 View만 교체하.
private struct SplashPlaceholderView: View {
    @Environment(AppModel.self) private var appModel

    var body: some View {
        VStack(spacing: 24) {
            Text("OVO")
                .font(.system(size: 72, weight: .bold))
                .fontWeight(.bold)

            Text("가상 캐릭터 오보와 만나는 공간으로 들어가기 전에 필요한 준비를 시작합니다.")
                .font(.title3)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 520)

            Button {
                appModel.finishSplash()
            } label: {
                Text("시작하기")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .frame(maxWidth: 360)
        }
    }
}

private struct ImmersiveEntryView: View {
    @Environment(AppModel.self) private var appModel

    var body: some View {
        VStack(spacing: 24) {
            Model3D(named: "Scene", bundle: realityKitContentBundle)
                .padding(.bottom, 20)

            Text("오보와 만날 준비가 되었어요.")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text("아래 버튼을 눌러 immersive view를 열고 오보와 상호작용해 보세요.")
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 520)

            ToggleImmersiveSpaceButton()

            if appModel.appPhase == .immersive {
                Text("Immersive Space 실행 중")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview(windowStyle: .automatic) {
    ContentView()
        .environment(AppModel())
}
