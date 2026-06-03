import SwiftUI

struct ControlPanelView: View {
    @Environment(AppModel.self) private var appModel
    let sceneCoordinator: RealitySceneCoordinator?

    @Environment(\.openImmersiveSpace) private var openImmersiveSpace
    @Environment(\.dismissImmersiveSpace) private var dismissImmersiveSpace
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some View {
        HStack(alignment: .top, spacing: 20) {
            controlButtons
            selectedPanel
        }
        .animation(.easeInOut(duration: 0.25), value: appModel.selectedMode)
    }
    
    // 버튼에서 직접 공간 전환 요청을 하면 안됨
    private var controlButtons: some View {
        VStack(spacing: 12) {
            Button {
//                openFullImmersiveSpace()
                // 현재 full이면 mixed로 mixed면 full로
                appModel.isShowingFull.toggle()
            } label: {
                Label("Full", systemImage: "photo")
            }
            .buttonStyle(.borderedProminent)
            .disabled(appModel.immersiveSpaceState == .inTransition) // 전환 중에 연타 방지

            
            Button {
                togglePanel(.info)
            } label: {
                Label("Tutorial", systemImage: "questionmark.circle")
            }
            .buttonStyle(.bordered)
            .tint(appModel.selectedMode == .info ? .accentColor : nil)

            
            Button {
                togglePanel(.setting)
            } label: {
                Label("Setting", systemImage: "gearshape")
            }
            .buttonStyle(.bordered)
            .tint(appModel.selectedMode == .setting ? .accentColor : nil)
        }
        .padding(16)
        .glassBackgroundEffect()
    }

    @ViewBuilder
    private var selectedPanel: some View {
        switch appModel.selectedMode {
        case .info:
            TutorialView {
                appModel.selectedMode = nil
            }
            .frame(width: 600, height: 600)
            .glassBackgroundEffect()
            .transition(.opacity.combined(with: .move(edge: .leading)))

        case .setting:
            SettingView(sceneCoordinator: sceneCoordinator) {
                appModel.selectedMode = nil
            }
            .frame(width: 520, height: 520)
            .glassBackgroundEffect()
            .transition(.opacity.combined(with: .move(edge: .leading)))

        case .full, .none:
            EmptyView()
        }
    }

    private func togglePanel(_ mode: AppModel.ControlMode) {
        if appModel.selectedMode == mode {
            appModel.selectedMode = nil
        } else {
            appModel.selectedMode = mode
        }
    }

//    private func openFullImmersiveSpace() {
//        Task {
//            appModel.selectedMode = nil
//
//            await dismissImmersiveSpace()
//
//            let result = await openImmersiveSpace(id: appModel.fullSpaceID)
//
//            if case .opened = result {
//                dismissWindow(id: "main")
//            }
//        }
//    }
}
