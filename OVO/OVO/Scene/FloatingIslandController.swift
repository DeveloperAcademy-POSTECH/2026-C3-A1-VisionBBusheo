import RealityKit

final class FloatingIslandController {
    let rootEntity = Entity()
    let visualRoot = Entity()
    let panelAnchor = Entity()
    let dragHandle = Entity()

    private var mixedIslandModel: Entity?
    private var fullIslandModel: Entity?
    private var controlPanel: Entity?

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
        mixedIslandModel = scene
        visualRoot.addChild(scene)
    }

    func attachIslandModels(mixed: Entity, full: Entity) {
        mixedIslandModel = mixed
        fullIslandModel = full

        visualRoot.addChild(mixed)
        visualRoot.addChild(full)
    }

    func configureControlPanel(
        _ panel: Entity,
        isShowingFull: Bool
    ) {
        controlPanel = panel
        updateMode(isShowingFull: isShowingFull)
    }

    func updateMixedRootPosition(_ position: SIMD3<Float>) {
        rootEntity.position = position
    }

    func updateMode(isShowingFull: Bool) {
        mixedIslandModel?.isEnabled = !isShowingFull
        fullIslandModel?.isEnabled = isShowingFull

        updateControlPanelPosition()
    }

    func updateControlPanelPosition() {
        guard let controlPanel else { return }
        controlPanel.position = mixedPanelPosition()
    }

    func mixedPanelPosition() -> SIMD3<Float> {
        FloatingIslandPlacement.mixedPanelPosition(for: rootEntity.position)
    }

    func configureFullSign(_ sign: Entity) {
        sign.isEnabled = false
    }
}
