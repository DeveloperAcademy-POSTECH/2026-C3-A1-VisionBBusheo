import SwiftUI

struct SettingView: View {
    @Environment(AppModel.self) private var appModel
    @State private var isDebugConsolePresented = false

    let sceneCoordinator: RealitySceneCoordinator?
    var onClose: () -> Void = {}

    private var settingItems: [SettingItem] {
        var items: [SettingItem] = [.credit]

        if SceneConfig.shouldShowOpenSourceLicense {
            items.append(.openSourceLicense)
        }

        if SceneConfig.shouldShowPrivacyPolicy {
            items.append(.privacyPolicy)
        }

        return items
    }

    var body: some View {
        let bgVolume = Binding<Double>(
            get: { appModel.backgroundVolume / 100 },
            set: { appModel.backgroundVolume = $0 * 100 }
        )

        let sfxVolume = Binding<Double>(
            get: { appModel.soundEffectVolume / 100 },
            set: { appModel.soundEffectVolume = $0 * 100 }
        )

        let positionalVolume = Binding<Double>(
            get: { appModel.positionalVolume / 100 },
            set: { appModel.positionalVolume = $0 * 100 }
        )

        NavigationStack {
            VStack(alignment: .leading) {
                headerView
                
                Spacer()
                
                VStack(alignment: .leading, spacing: 24) {
                    VStack(spacing: 32) {
                        SettingSliderRow(
                            title: "배경음",
                            value: bgVolume
                        )

                        SettingSliderRow(
                            title: "효과음",
                            value: sfxVolume
                        )

                        SettingSliderRow(
                            title: "환경음",
                            value: positionalVolume
                        )
                    }

                    Divider()

                    if SceneConfig.shouldShowDebugConsole {
                        debugConsoleButton

                        if isDebugConsolePresented {
                            DebugConsoleView(sceneCoordinator: sceneCoordinator)
                                .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }

                    VStack(spacing: 24) {
                        ForEach(settingItems) { item in
                            NavigationLink {
                                destinationView(for: item)
                            } label: {
                                SettingNavigationRow(title: item.title)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    
                    Spacer()

                    Text("현재 버전 1.0.0")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(24)
            .toolbar(.hidden, for: .navigationBar)
        }
        .onAppear {
            sceneCoordinator?.setBackgroundMusicVolume(appModel.backgroundVolume)
            sceneCoordinator?.setSoundEffectVolume(appModel.soundEffectVolume)
            sceneCoordinator?.setPositionalVolume(appModel.positionalVolume)
        }
        .onChange(of: appModel.backgroundVolume) { _, newValue in
            sceneCoordinator?.setBackgroundMusicVolume(newValue)
        }
        .onChange(of: appModel.soundEffectVolume) { _, newValue in
            sceneCoordinator?.setSoundEffectVolume(newValue)
        }
        .onChange(of: appModel.positionalVolume) { _, newValue in
            sceneCoordinator?.setPositionalVolume(newValue)
        }
    }

    private var headerView: some View {
        ZStack {
            Text("설정")
                .font(.title)
                .frame(maxWidth: .infinity, alignment: .center)

            HStack {
                Spacer()

                Button {
                    onClose()
                } label: {
                    Image(systemName: "xmark")
                        .font(.title)
                }
                .buttonStyle(.bordered)
                .clipShape(Circle())
            }
        }
        .padding(.bottom, 42)
    }

    private var debugConsoleButton: some View {
        Button {
            isDebugConsolePresented.toggle()
        } label: {
            HStack {
                if isDebugConsolePresented {
                    Label("디버그 콘솔 끄기", systemImage: "terminal")
                } else {
                    Label("디버그 콘솔 켜기", systemImage: "terminal")
                }

                Spacer()

                Image(systemName: isDebugConsolePresented ? "chevron.up" : "chevron.down")
                    .opacity(0.5)
            }
            .font(.title3)
            .padding(.vertical, 12)
        }
        .buttonStyle(.bordered)
    }

    @ViewBuilder
    private func destinationView(for item: SettingItem) -> some View {
        switch item {
        case .credit:
            CreditView()

        case .openSourceLicense:
            OpenSourceLicenseView()

        case .privacyPolicy:
            PrivacyPolicyView()
        }
    }
}

private enum SettingItem: Identifiable {
    case credit
    case openSourceLicense
    case privacyPolicy

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .credit:
            return "크레딧"
        case .openSourceLicense:
            return "오픈소스 라이선스"
        case .privacyPolicy:
            return "개인정보 처리방침"
        }
    }
}

private struct SettingSliderRow: View {
    let title: LocalizedStringKey
    @Binding var value: Double

    var body: some View {
        HStack(spacing: 28) {
            Text(title)
                .font(.body)
                .lineLimit(1)
                .frame(width: 96, alignment: .leading)

            Slider(value: $value)
                .controlSize(.small)
                .scaleEffect(x: 1.0, y: 0.65, anchor: .center)
                .frame(height: 24)
        }
    }
}

private struct SettingNavigationRow: View {
    let title: LocalizedStringKey

    var body: some View {
        HStack {
            Text(title)
                .font(.body)

            Spacer()

            Image(systemName: "chevron.right")
                .opacity(0.5)
        }
    }
}

#Preview(windowStyle: .automatic) {
    SettingView(sceneCoordinator: nil)
}
