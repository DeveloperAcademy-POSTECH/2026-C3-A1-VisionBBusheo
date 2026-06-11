import RealityKit

final class FloatingIslandController {
    let rootEntity = Entity()
    let visualRoot = Entity()
    let panelAnchor = Entity()
    let dragHandle = Entity()
    let fullDragHandle = Entity()

    private var fullSign: Entity?

    init() {
        rootEntity.name = SceneConfig.islandRootEntityName
        visualRoot.name = SceneConfig.islandVisualRootName
        panelAnchor.name = SceneConfig.islandPanelAnchorName
        panelAnchor.position = SceneConfig.islandPanelOffset

        dragHandle.name = SceneConfig.mixedIslandDragHandleName
        dragHandle.position = SceneConfig.mixedIslandDragHandlePosition
        dragHandle.components.set(InputTargetComponent())
        dragHandle.components.set(CollisionComponent(
            shapes: [.generateBox(size: SceneConfig.mixedIslandDragHandleCollisionSize)]
        ))

        fullDragHandle.name = SceneConfig.fullIslandDragHandleName
        fullDragHandle.components.set(InputTargetComponent())
        fullDragHandle.components.set(CollisionComponent(
            shapes: [.generateBox(size: SceneConfig.fullIslandDragHandleCollisionSize)]
        ))

        rootEntity.addChild(visualRoot)
        rootEntity.addChild(panelAnchor)
        rootEntity.addChild(dragHandle)
    }

    func configureMixedRoot(at position: SIMD3<Float>) {
        rootEntity.position = position

        var billboard = BillboardComponent()
        billboard.blendFactor = 0.5
        rootEntity.components.set(billboard)
    }

    func attachMixedScene(_ scene: Entity) {
        visualRoot.addChild(scene)
    }

    func updateMixedRootPosition(_ position: SIMD3<Float>) {
        rootEntity.position = position
    }

    func mixedPanelPosition() -> SIMD3<Float> {
        FloatingIslandPlacement.mixedPanelPosition(for: rootEntity.position)
    }

    func configureFullSign(_ sign: Entity) {
        fullSign = sign
    }

    func prepareFullDragHandle() -> Entity? {
        guard let fullSign else { return nil }

        fullDragHandle.position = FloatingIslandPlacement.fullHandlePosition(
            for: fullSign.position(relativeTo: nil)
        )

        return fullDragHandle
    }

    func isFullDragHandle(_ entity: Entity) -> Bool {
        entity == fullDragHandle
    }

    func fullDragHandlePosition() -> SIMD3<Float> {
        fullDragHandle.position
    }

    func fullSignPosition() -> SIMD3<Float>? {
        fullSign?.position
    }

    func updateFullDrag(
        handleStartPosition: SIMD3<Float>,
        signStartPosition: SIMD3<Float>,
        sceneOffset: SIMD3<Float>
    ) {
        guard let fullSign else { return }

        fullDragHandle.position = handleStartPosition + sceneOffset

        let parentScale = fullSign.parent?.scale(relativeTo: nil) ?? SIMD3<Float>(1, 1, 1)
        fullSign.position = signStartPosition + sceneOffset / parentScale
    }

    func fullPanelPosition() -> SIMD3<Float> {
        FloatingIslandPlacement.fullPanelPosition(for: fullDragHandle.position)
    }

    func removeFullDragHandle() {
        fullDragHandle.removeFromParent()
    }
}
