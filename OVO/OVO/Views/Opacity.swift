import RealityKit
import Foundation

extension Entity {
    func fadeOpacity(to target: Float, duration: TimeInterval) {
        let current = components[OpacityComponent.self]?.opacity ?? 1
        guard abs(current - target) > 0.001 else { return }

        let animation = FromToByAnimation(
            from: current,
            to: target,
            duration: duration,
            timing: .easeInOut,
            bindTarget: .opacity
        )

        guard let resource = try? AnimationResource.generate(with: animation) else {
            components.set(OpacityComponent(opacity: target))
            return
        }

        playAnimation(resource)
    }
}
