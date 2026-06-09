// Swift에서 Lottie 이미지를 보여주기 위해서는 Lottie를 불러와야 함

import SwiftUI
import Lottie

struct LottieView: UIViewRepresentable {
    var name: String
    var loopMode: LottieLoopMode = .loop

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        let animationView = LottieAnimationView()

        animationView.animation = LottieAnimationCache.animation(named: name)
        animationView.contentMode = .scaleAspectFit
        animationView.loopMode = loopMode
        animationView.play()

        animationView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(animationView)

        NSLayoutConstraint.activate([
            animationView.heightAnchor.constraint(equalTo: view.heightAnchor),
            animationView.widthAnchor.constraint(equalTo: view.widthAnchor),
            animationView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            animationView.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])

        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {}
}

// 한 번 읽은 animation을 재사용 로직
enum LottieAnimationCache {
    private static var cache: [String: LottieAnimation] = [:]

    static func animation(named name: String) -> LottieAnimation? {
        if let cached = cache[name] {
            return cached
        }

        if let animation = LottieAnimation.named(name) {
            cache[name] = animation
            return animation
        }

        if let path = Bundle.main.path(
            forResource: name,
            ofType: "json",
            inDirectory: "resources"
        ) {
            let animation = LottieAnimation.filepath(path)
            cache[name] = animation
            return animation
        }

        return nil
    }

    static func preload(_ names: [String]) {
        for name in names {
            _ = animation(named: name)
        }
    }
}
