import SwiftUI

struct ImmersiveEntryView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow
    @Environment(\.openImmersiveSpace) private var openImmersiveSpace

    @State private var isOpeningImmersiveSpace = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: 0) {
                Text("오보와 만날 시간입니다!")
                    .padding(12)
                    .font(.title)
                    .foregroundStyle(.primary)

                Text("자유롭게 터치하거나 손 위에 올려 교감해 보세요.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(6)

                LottieView(name: "start_window")
                    .frame(width: 400, height: 300)
                    .scaleEffect(1.2)
            }

            Spacer()

            HStack {
                Spacer()

                Button {
                    meetOVO()
                } label: {
                    if isOpeningImmersiveSpace {
                        ProgressView()
                            .frame(width: 540, height: 60)
                    } else {
                        Text("만나러 가기")
                            .font(.title3)
                            .foregroundStyle(.primary)
                            .frame(width: 540, height: 60)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isOpeningImmersiveSpace)

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
        }
        .padding()
        .frame(width: 600, height: 600)
    }
    
    private func meetOVO() {
        Task { @MainActor in
            await appModel.refreshPermissionStatus()

            let shouldShowPermissionNotice = !appModel.canUseHandInteraction

            await openImmersiveExperience(
                shouldShowPermissionNotice: shouldShowPermissionNotice
            )
        }
    }
    
    private func openImmersiveExperience(
        shouldShowPermissionNotice: Bool
    ) async {
        guard appModel.immersiveSpaceState != .open else {
            if shouldShowPermissionNotice {
                openWindow(id: appModel.permissionNoticeWindowID)
            }

            dismissWindow(id: appModel.mainWindowID)
            return
        }

        isOpeningImmersiveSpace = true
        appModel.isShowingFull = false
        appModel.immersiveSpaceState = .inTransition

        let result = await openImmersiveSpace(id: appModel.immersiveSpaceID)

        switch result {
        case .opened:
            appModel.immersiveSpaceState = .open
            appModel.enterImmersiveExperience()

            if shouldShowPermissionNotice {
                openWindow(id: appModel.permissionNoticeWindowID)
            }

            try? await Task.sleep(for: .milliseconds(100))

            dismissWindow(id: appModel.mainWindowID)

        case .userCancelled, .error:
            appModel.immersiveSpaceState = .closed

        @unknown default:
            appModel.immersiveSpaceState = .closed
        }

        isOpeningImmersiveSpace = false
    }
}

#Preview(windowStyle: .automatic) {
    ImmersiveEntryView()
        .environment(AppModel())
}
