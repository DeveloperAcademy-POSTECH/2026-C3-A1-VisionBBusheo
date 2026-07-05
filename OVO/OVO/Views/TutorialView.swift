import SwiftUI

struct TutorialView: View {
    @State private var currentPage = 0

    private let totalPages = 7
    var onStart: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $currentPage) {
                TutorialPageView(
                    title: "1. 오보를 터치하기",
                    description: "오보를 손으로 터치하면 오보가 소리를 내며 반응합니다.",
                    lottieName: "tutorial_1",
                    shouldLoadLottie: abs(currentPage - 0) <= 1
                )
                .tag(0)

                TutorialPageView(
                    title: "2. 오보를 손 위에 올리기",
                    description: "손바닥을 위로 하여 손을 활짝 펼치면 오보가 당신의 손 위에 올라옵니다.",
                    lottieName: "tutorial_2",
                    shouldLoadLottie: abs(currentPage - 1) <= 1
                )
                .tag(1)
                
                TutorialPageView(
                    title: "3. 오보를 쓰다듬기",
                    description: "오보를 가까이에서 부드럽게 쓰다듬으면 오보가 즐거워합니다.",
                    lottieName: "tutorial_3",
                    shouldLoadLottie: abs(currentPage - 2) <= 1
                )
                .tag(2)

                TutorialPageView(
                    title: "4. 오보의 공간으로 들어가기",
                    description: "공중섬에 있는 집 아이콘을 누르면 오보의 공간으로 들어갈 수 있습니다.",
                    lottieName: "tutorial_4",
                    shouldLoadLottie: abs(currentPage - 3) <= 1
                )
                .tag(3)

                TutorialPageView(
                    title: "5. 당신의 공간으로 돌아오기",
                    description: "오보의 공간에서 집 아이콘을 다시 누르면 당신의 공간으로 돌아올 수 있습니다.",
                    lottieName: "tutorial_5",
                    shouldLoadLottie: abs(currentPage - 4) <= 1
                )
                .tag(4)

                TutorialPageView(
                    title: "6. 튜토리얼 및 설정 보기",
                    description: "공중섬 옆의 버튼으로 언제든지 튜토리얼과 설정창을 다시 열 수 있습니다.",
                    lottieName: "tutorial_6",
                    shouldLoadLottie: abs(currentPage - 5) <= 1
                )
                .tag(5)
                
                TutorialPageView(
                    title: "7. 공중섬 움직이기",
                    description: "공중섬을 핀치한 채로 움직여 원하는 위치에 놓을 수 있습니다.",
                    lottieName: "tutorial_7",
                    shouldLoadLottie: abs(currentPage - 6) <= 1
                )
                .tag(6)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))

            HStack {
                Spacer()

                if currentPage == totalPages - 1 {
                    Button {
                        onStart()
                    } label: {
                        Text("다음으로")
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .frame(width: 110, height: 50)
                    }
                    .buttonStyle(.borderedProminent)
                    .transition(.opacity.combined(with: .scale))
                } else {
                    Button {
                        withAnimation {
                            currentPage = totalPages - 1
                        }
                    } label: {
                        Text("건너뛰기")
                            .font(.body)
                            .foregroundStyle(.primary)
                            .frame(width: 110, height: 50)
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
        .padding(24)
        .frame(width: 600, height: 600)
    }
}

private struct TutorialPageView: View {
    let title: LocalizedStringKey
    let description: LocalizedStringKey
    let lottieName: String
    let shouldLoadLottie: Bool

    var body: some View {
        VStack(spacing: 56) {
            VStack(spacing: 12) {
                Text(title)
                    .font(.title)
                    .foregroundStyle(.primary)

                Text(description)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            // Tutorial 버퍼링 방지를 위해 로티 파일 LazyLoad
            Group {
                if shouldLoadLottie {
                    LottieView(name: lottieName)
                } else {
                    Color.clear
                }
            }
            .frame(width: 552, height: 280)
            .scaleEffect(1.2)
            .padding(.bottom, 42)
        }
    }
}

#Preview(windowStyle: .automatic) {
    TutorialView {}
}
