import SwiftUI

struct SettingView: View {
    @Environment(AppModel.self) private var appModel
    @State private var bgVolume: Double = 0.1
    @State private var isDebugConsolePresented = false

    let sceneCoordinator: RealitySceneCoordinator?

    var onClose: () -> Void = {}

    var body: some View {
        let sfxVolume = Binding<Double>(
            get: {
                appModel.soundEffectVolume / 100
            },
            set: { newValue in
                appModel.soundEffectVolume = newValue * 100
            }
        )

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

                            Slider(value: $bgVolume)
                        }

                        HStack {
                            Text("효과음")
                                .font(.title3)
                                .frame(width: 60, alignment: .leading)

                            Slider(value: sfxVolume)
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
                        ForEach(["크레딧", "오픈소스 라이선스", "개인정보 처리방침"], id: \.self) { item in
                            Button {
                            } label: {
                                HStack {
                                    Text(item)
                                        .font(.title3)

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .opacity(0.5)
                                }
                                .padding(.vertical, 16)
                            }
                            .buttonStyle(.plain)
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
        .onAppear {
            sceneCoordinator?.setSoundEffectVolume(appModel.soundEffectVolume)
        }
        .onChange(of: appModel.soundEffectVolume) { _, newValue in
            sceneCoordinator?.setSoundEffectVolume(newValue)
        }
    }
}

#Preview(windowStyle: .automatic) {
    SettingView(sceneCoordinator: nil)
}
