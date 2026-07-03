import SwiftUI

struct ControlPanelView: View {
    @Environment(AppModel.self) private var appModel
    let sceneCoordinator: RealitySceneCoordinator?
    
    @State private var isTransitioning = false

    private let buttonPanelWidth: CGFloat = 140  // 92
    private let contentPanelWidth: CGFloat = 600
    private let contentPanelHeight: CGFloat = 600
    private let gap: CGFloat = 20

    var body: some View {
        ZStack(alignment: .topLeading) {
            controlButtons
                .frame(width: buttonPanelWidth, alignment: .topLeading)

            selectedPanel
                .frame(width: contentPanelWidth, height: contentPanelHeight)
                .offset(x: buttonPanelWidth + gap, y: 0)
        }
        .frame(
            width: buttonPanelWidth + gap + contentPanelWidth,
            height: contentPanelHeight,
            alignment: .topLeading
        )
        .animation(.easeInOut(duration: 0.25), value: appModel.selectedMode)
        .opacity(isTransitioning ? 0 : 1)
        .animation(.easeInOut(duration: 0.35), value: isTransitioning)
    }

    private var controlButtons: some View {
        VStack(spacing: 50) {  // 12
            ControlPanelIconButton(
                imageName: "Home",
                accessibilityLabel: "Full",
//                isSelected: appModel.isShowingFull,
//                isDisabled: appModel.immersiveSpaceState == .inTransition
                isSelected: appModel.immersionLevel != .mixed,
                isDisabled: appModel.immersiveSpaceState == .inTransition || isTransitioning
            ) {
                appModel.selectedMode = nil
                switch appModel.immersionLevel {
                case .mixed:       appModel.immersionLevel = .progressive
                case .progressive: appModel.immersionLevel = .full
                case .full:        appModel.immersionLevel = .mixed
                }
//                appModel.isShowingFull.toggle()
                transitionImmersionLevel()
            }

            ControlPanelIconButton(
                imageName: "Tutorial",
                accessibilityLabel: "Tutorial",
                isSelected: appModel.selectedMode == .info
            ) {
                togglePanel(.info)
            }

            ControlPanelIconButton(
                imageName: "Setting",
                accessibilityLabel: "Setting",
                isSelected: appModel.selectedMode == .setting
            ) {
                togglePanel(.setting)
            }
        }
        .padding(24) //
        .frame(width: buttonPanelWidth)
        .glassBackgroundEffect(
            in: RoundedRectangle(cornerRadius: 200)
        )
    }

    @ViewBuilder
    private var selectedPanel: some View {
        switch appModel.selectedMode {
        case .info:
            TutorialView {
                appModel.selectedMode = nil
            }
            .frame(width: contentPanelWidth, height: contentPanelHeight)
            .glassBackgroundEffect()
            .transition(.opacity)

        case .setting:
            SettingView(sceneCoordinator: sceneCoordinator) {
                appModel.selectedMode = nil
            }
            .frame(width: 520, height: 520)
            .frame(width: contentPanelWidth, height: contentPanelHeight)
            .glassBackgroundEffect()
            .transition(.opacity)

        case .full, .none:
            Color.clear
                .frame(width: contentPanelWidth, height: contentPanelHeight)
        }
    }
    
    private func transitionImmersionLevel() {
       appModel.selectedMode = nil
       Task { @MainActor in
           withAnimation(.easeOut(duration: 0.35)) { isTransitioning = true }
           try? await Task.sleep(for: .milliseconds(350))

           switch appModel.immersionLevel {
           case .mixed:       appModel.immersionLevel = .progressive
           case .progressive: appModel.immersionLevel = .full
           case .full:        appModel.immersionLevel = .mixed
           }

           withAnimation(.easeIn(duration: 0.35)) { isTransitioning = false }
       }
    }

    private func togglePanel(_ mode: AppModel.ControlMode) {
        if appModel.selectedMode == mode {
            appModel.selectedMode = nil
        } else {
            appModel.selectedMode = mode
        }
    }
}


private struct ControlPanelIconButton: View {
    let imageName: String
    let accessibilityLabel: String
    let isSelected: Bool
    var isDisabled: Bool = false
    let action: () -> Void

    private let buttonSize: CGFloat = 120  // 60
    private let iconSize: CGFloat = 80  // 44

    var body: some View {
        Button {
            action()
        } label: {
            Image(imageName)
                .resizable()
                .renderingMode(.template)
                .scaledToFit()
                .frame(width: iconSize, height: iconSize)
                .frame(width: buttonSize, height: buttonSize)
        }
        .buttonBorderShape(.circle)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.45 : 1)
        .accessibilityLabel(accessibilityLabel)
    }
}
