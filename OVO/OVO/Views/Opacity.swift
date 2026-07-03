import RealityKit
import Foundation

extension Entity {
    /// OpacityComponent를 부드럽게 목표값까지 애니메이션
    func fadeOpacity(to target: Float, duration: TimeInterval) {
        // 현재 opacity 값 (없으면 1로 간주)
        let current = components[OpacityComponent.self]?.opacity ?? 1

        // 값이 사실상 같으면 스킵 (매 update 호출마다 재생 방지)
        guard abs(current - target) > 0.001 else { return }

        let animation = FromToByAnimation(
            from: current,
            to: target,
            duration: duration,
            timing: .easeInOut,
            bindTarget: .opacity
        )

        guard let resource = try? AnimationResource.generate(with: animation) else {
            // 애니메이션 생성 실패 시 즉시 적용
            components.set(OpacityComponent(opacity: target))
            return
        }

        playAnimation(resource)
    }
}
