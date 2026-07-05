import SwiftUI

struct TutorialView: View {
    @State private var currentPage = 0

    private let totalPages = 5
    var onStart: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $currentPage) {
                TutorialPageView(
                    title: "1. 오보를 터치하기",
                    description: "오보를 손으로 터치하면 오보가 빛을 내며 반응합니다.",
                    lottieName: "tutorial_1",
                    shouldLoadLottie: abs(currentPage - 0) <= 1
                )
                .tag(0)

                TutorialPageView(
                    title: "2. 오보를 손 위에 올리기",
                    description: "손바닥이 보이게 손을 펼치면 오보가 당신의 손 위에 올라옵니다.",
                    lottieName: "tutorial_2",
                    shouldLoadLottie: abs(currentPage - 1) <= 1
                )
                .tag(1)

                TutorialPageView(
                    title: "3. 오보의 공간으로 들어가기",
                    description: "공중섬에 있는 집 아이콘을 클릭하면 오보의 공간으로 들어갈 수 있습니다.",
                    lottieName: "tutorial_3",
                    shouldLoadLottie: abs(currentPage - 2) <= 1
                )
                .tag(2)

                TutorialPageView(
                    title: "4. 당신의 공간으로 돌아오기",
                    description: "오보의 공간으로 들어간 후, 공중섬에 있는 집 아이콘을 다시 클릭하면\n당신의 공간으로 돌아올 수 있습니다.",
                    lottieName: "tutorial_4",
                    shouldLoadLottie: abs(currentPage - 3) <= 1
                )
                .tag(3)

                TutorialPageView(
                    title: "5. 튜토리얼 및 설정 보기",
                    description: "공중섬 옆에 버튼이 있어 언제 어디서든 튜토리얼 및 설정창을 볼 수 있습니다.",
                    lottieName: "tutorial_5",
                    shouldLoadLottie: abs(currentPage - 4) <= 1
                )
                .tag(4)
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
