import Foundation

enum FloatingIslandPlacement {
    static func mixedPanelPosition(for islandRootPosition: SIMD3<Float>) -> SIMD3<Float> {
        islandRootPosition + SceneConfig.islandPanelOffset
    }
}
