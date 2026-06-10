import SwiftUI

struct SettingView: View {
    @Environment(AppModel.self) private var appModel
//    @State private var bgVolume: Double = 0.1
    @State private var isDebugConsolePresented = false

    let sceneCoordinator: RealitySceneCoordinator?
    var onClose: () -> Void = {}

    private var settingItems: [String] {
        var items = ["크레딧"]

        if SceneConfig.shouldShowOpenSourceLicense {
            items.append("오픈소스 라이선스")
        }

        if SceneConfig.shouldShowPrivacyPolicy {
            items.append("개인정보 처리방침")
        }

        return items
    }

    var body: some View {
        let bgVolume = Binding<Double>(
            get: { appModel.backgroundVolume / 100},
            set: { appModel.backgroundVolume = $0 * 100 }
        )
        
        let sfxVolume = Binding<Double>(
            get: { appModel.soundEffectVolume / 100},
            set: { newValue in
                appModel.soundEffectVolume = newValue * 100
            }
        )
        
        let positionalVolume = Binding<Double>(
            get: { appModel.positionalVolume / 100},
            set: { appModel.positionalVolume = $0 * 100 }
        )

        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                ZStack {
                    Text("Setting")
                        .font(.largeTitle)
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity, alignment: .center)

                    HStack {
                        Spacer()
                        Button {
                            onClose()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.title3)
                        }
                        .buttonStyle(.bordered)
                        .clipShape(Circle())
                    }
                }
                .padding(.vertical, 20)

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        VStack(spacing: 40) {
                            HStack {
                                Text("배경음")
                                    .font(.title3)
                                    .frame(width: 60, alignment: .leading)

                                Slider(value: bgVolume)
                            }

                            HStack {
                                Text("효과음")
                                    .font(.title3)
                                    .frame(width: 60, alignment: .leading)

                                Slider(value: sfxVolume)
                            }
                            
                            HStack {
                                Text("환경음")
                                    .font(.title3)
                                    .frame(width: 60, alignment: .leading)

                                Slider(value: positionalVolume)
                            }
                        }
                        .padding(.bottom, 24)

                        Divider()
                            .padding(.bottom, 8)

                        if SceneConfig.shouldShowDebugConsole {
                            Button {
                                isDebugConsolePresented.toggle()
                            } label: {
                                HStack {
                                    Label(
                                        isDebugConsolePresented ? "디버그 콘솔 끄기" : "디버그 콘솔 켜기",
                                        systemImage: "terminal"
                                    )

                                    Spacer()

                                    Image(systemName: isDebugConsolePresented ? "chevron.up" : "chevron.down")
                                        .opacity(0.5)
                                }
                                .font(.title3)
                                .padding(.vertical, 12)
                            }
                            .buttonStyle(.bordered)

                            if isDebugConsolePresented {
                                DebugConsoleView(sceneCoordinator: sceneCoordinator)
                                    .transition(.opacity.combined(with: .move(edge: .top)))
                            }
                        }

                        VStack(spacing: 20) {
                            ForEach(settingItems, id: \.self) { item in
                                if item == "크레딧" {
                                    NavigationLink {
                                        CreditView()
                                            .padding(30)
                                    } label: {
                                        SettingNavigationRow(title: item)
                                    }
                                    .buttonStyle(.plain)
                                } else {
                                    NavigationLink {
                                        if item == "오픈소스 라이선스" {
                                            OpenSourceLicenseView()
                                                .padding(30)
                                        } else {
                                            PrivacyPolicyView()
                                                .padding(30)
                                        }
                                    } label: {
                                        SettingNavigationRow(title: item)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        Text("현재 버전 1.0.0")
                            .font(.footnote)
                            .opacity(0.4)
                            .padding(.top, 8)
                    }
                }
            }
            .padding(30)
            .toolbar(.hidden, for: .navigationBar)
        }
        .onAppear {
            /// 진입 시 현재 값 한 번 적용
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
}

private struct SettingNavigationRow: View {
    let title: String

    var body: some View {
        HStack {
            Text(title)
                .font(.title3)

            Spacer()

            Image(systemName: "chevron.right")
                .opacity(0.5)
        }
        .padding(.vertical, 16)
    }
}

#Preview(windowStyle: .automatic) {
    SettingView(sceneCoordinator: nil)
}
