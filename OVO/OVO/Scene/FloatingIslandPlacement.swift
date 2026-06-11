import Foundation

enum FloatingIslandPlacement {
    static func mixedPanelPosition(for islandRootPosition: SIMD3<Float>) -> SIMD3<Float> {
        islandRootPosition + SceneConfig.islandPanelOffset
    }

    static func fullHandlePosition(for signWorldPosition: SIMD3<Float>) -> SIMD3<Float> {
        signWorldPosition + SceneConfig.fullIslandDragHandleOffset
    }

    static func fullPanelPosition(for handlePosition: SIMD3<Float>) -> SIMD3<Float> {
        handlePosition + SceneConfig.fullIslandPanelOffset
    }
}
