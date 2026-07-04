import SwiftUI

struct ControlPanelView: View {
    @Environment(AppModel.self) private var appModel
    let sceneCoordinator: RealitySceneCoordinator?
    
    @State private var isTransitioning = false
    @State private var transitionTask: Task<Void, Never>?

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
        .opacity(isTransitioning ? 0 : 1)
        .animation(.easeInOut(duration: 0.35), value: isTransitioning)
        .onDisappear {                   
            transitionTask?.cancel()
            isTransitioning = false
        }
    }

    private var controlButtons: some View {
        VStack(spacing: 50) {  // 12
            ControlPanelIconButton(
                imageName: "Home",
                accessibilityLabel: "Full",
                isSelected: appModel.immersionLevel != .mixed,
                isDisabled: appModel.immersiveSpaceState == .inTransition || isTransitioning
            ) {
                appModel.selectedMode = nil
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
       transitionTask?.cancel() /// 기존 Task 취소
       appModel.selectedMode = nil
        
        transitionTask = Task { @MainActor in
            // 1. 현재 화면을 서서히 페이드 아웃
            withAnimation(.easeOut(duration: 0.35)) { isTransitioning = true }

            do {
                try await Task.sleep(for: .milliseconds(350))
            } catch {
                withAnimation { isTransitioning = false }
                return
            }

            // 2. 화면이 가려진 사이에 실제 모드 전환 (mixed ↔ full 토글)
            appModel.immersionLevel = (appModel.immersionLevel == .full) ? .mixed : .full

            // 3. 새 화면을 서서히 페이드 인
            try? await Task.sleep(for: .milliseconds(600))  // 전환 반영 살짝 대기
            withAnimation(.easeIn(duration: 0.35)) { isTransitioning = false }
            }
    }
    
//    private func transitionImmersionLevel() {
//        appModel.selectedMode = nil
//        Task { @MainActor in
//                withAnimation(.easeOut(duration: 0.25)) {
//                    isTransitioning = true
//                }
//
//                try? await Task.sleep(for: .milliseconds(250))
//
//                appModel.immersionLevel = appModel.immersionLevel == .mixed ? .full: .mixed
//
//                try? await Task.sleep(for: .milliseconds(250))
//
//                withAnimation(.easeIn(duration: 0.25)) {
//                    isTransitioning = false
//                }
//            }
//    }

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
