import SwiftUI

struct SplashView: View {
    @Environment(AppModel.self) private var appModel

    @Environment(\.pushWindow) private var pushWindow
    @Environment(\.dismissWindow) private var dismissWindow

    @State private var isVisible = false
    @State private var didStart = false

    var body: some View {
        ZStack {
            Color.clear
                .ignoresSafeArea()

            VStack(spacing: 28) {
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 260)
                    .opacity(isVisible ? 1 : 0)
                    .scaleEffect(isVisible ? 1.0 : 0.92)
                    .animation(.easeOut(duration: 0.8), value: isVisible)

                Text("© 2026 VisionBBusheo\nAll Rights Reserved.")
                    .font(.system(size: 15, weight: .regular))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.9))
                    .opacity(isVisible ? 1 : 0)
                    .animation(.easeOut(duration: 0.8).delay(0.15), value: isVisible)
            }
            .padding(60)
        }
        .background(.clear)
        .task {
            guard !didStart else { return }
            didStart = true

            isVisible = true

            try? await Task.sleep(for: .seconds(2.0))

            withAnimation(.easeIn(duration: 0.35)) {
                isVisible = false
            }

            try? await Task.sleep(for: .seconds(0.35))

            appModel.finishSplash()

            // 다음 창을 엶과 동시에 종료하면 창 전환 애니메이션이 꼬여서 핸들이 남아보이기 때문에 0.1초 대기 후 splashWindow 종료
            pushWindow(id: appModel.mainWindowID)
            try? await Task.sleep(for: .milliseconds(100))
            dismissWindow(id: appModel.splashWindowID)
        }
    }
}

#Preview {
    SplashView()
        .environment(AppModel())
}
