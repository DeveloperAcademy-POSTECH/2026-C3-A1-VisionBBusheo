import SwiftUI

struct SplashView: View {
    let onFinish: () -> Void

    @State private var isVisible = false
    @State private var didStart = false
    
    private let appearDuration: Double = 0.8
    private let displayDuration: Double = 2.3
    private let disappearDuration: Double = 0.7

    var body: some View {
        ZStack {
            Color.clear
                .ignoresSafeArea()

            VStack(spacing: 28) {
                Image("Logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 260)

                Text("© 2026 VisionBBusheo\nAll Rights Reserved.")
                    .font(.system(size: 15, weight: .regular))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.9))
            }
            .padding(60)
            .opacity(isVisible ? 1 : 0)
            .scaleEffect(isVisible ? 1.0 : 0.96)
        }
        .background(.clear)
        .task {
            guard !didStart else { return }
            didStart = true
            
            // 버퍼링 방지를 위해 splashView에서 로티 파일 preload
            LottieAnimationCache.preload([
                "tutorial_1",
                "tutorial_2"
            ])

            withAnimation(.easeOut(duration: appearDuration)) {
                isVisible = true
            }

            do {
                // fade-in이 끝난 뒤에도 2초 정도 유지하고 싶다면
                try await Task.sleep(
                    for: .milliseconds(Int((appearDuration + 2.0) * 1000))
                )
                try Task.checkCancellation()

                withAnimation(.easeInOut(duration: disappearDuration)) {
                    isVisible = false
                }

                try await Task.sleep(
                    for: .milliseconds(Int((disappearDuration + 0.15) * 1000))
                )
                try Task.checkCancellation()

                onFinish()
            } catch {
                return
            }
        }
    }
}

#Preview {
    SplashView{}
}
