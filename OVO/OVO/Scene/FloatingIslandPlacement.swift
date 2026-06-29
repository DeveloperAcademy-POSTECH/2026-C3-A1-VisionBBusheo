import Foundation

enum FloatingIslandPlacement {
    static func panelPosition(for islandRootPosition: SIMD3<Float>) -> SIMD3<Float> {
        islandRootPosition + SceneConfig.islandPanelOffset
    }
}
