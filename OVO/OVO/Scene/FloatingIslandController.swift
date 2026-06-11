import RealityKit

final class FloatingIslandController {
    let rootEntity = Entity()
    let visualRoot = Entity()
    let panelAnchor = Entity()
    let dragHandle = Entity()

    private var mixedIslandModel: Entity?
    private var fullIslandModel: Entity?
    private var controlPanel: Entity?

    var hasIslandModels: Bool {
        mixedIslandModel != nil && fullIslandModel != nil
    }

    init() {
        rootEntity.name = SceneConfig.islandRootEntityName
        visualRoot.name = SceneConfig.islandVisualRootName
        panelAnchor.name = SceneConfig.islandPanelAnchorName
        panelAnchor.position = SceneConfig.islandPanelOffset

        dragHandle.name = SceneConfig.islandDragHandleName
        dragHandle.position = SceneConfig.islandDragHandlePosition
        dragHandle.components.set(InputTargetComponent())
        dragHandle.components.set(CollisionComponent(
            shapes: [.generateBox(size: SceneConfig.islandDragHandleCollisionSize)]
        ))

        rootEntity.addChild(visualRoot)
        rootEntity.addChild(panelAnchor)
        rootEntity.addChild(dragHandle)
    }

    func configureRoot(at position: SIMD3<Float>) {
        rootEntity.position = position

        var billboard = BillboardComponent()
        billboard.blendFactor = 0.5
        rootEntity.components.set(billboard)
    }

    @discardableResult
    func attachIslandModels(mixed: Entity, full: Entity) -> Bool {
        guard !hasIslandModels else { return false }

        mixedIslandModel = mixed
        fullIslandModel = full

        configureHoverInteraction(for: mixed)
        configureHoverInteraction(for: full)

        visualRoot.addChild(mixed)
        visualRoot.addChild(full)

        return true
    }

    func configureControlPanel(
        _ panel: Entity,
        isShowingFull: Bool
    ) {
        controlPanel = panel
        updateMode(isShowingFull: isShowingFull)
    }

    func updateRootPosition(_ position: SIMD3<Float>) {
        rootEntity.position = position
    }

    func updateMode(isShowingFull: Bool) {
        mixedIslandModel?.isEnabled = !isShowingFull
        fullIslandModel?.isEnabled = isShowingFull

        updateControlPanelPosition()
    }

    func updateControlPanelPosition() {
        guard let controlPanel else { return }
        controlPanel.position = panelPosition()
    }

    func panelPosition() -> SIMD3<Float> {
        FloatingIslandPlacement.panelPosition(for: rootEntity.position)
    }

    func configureFullSign(_ sign: Entity) {
        sign.isEnabled = false
    }

    private func configureHoverInteraction(for entity: Entity) {
        entity.components.set(InputTargetComponent())
        entity.components.set(HoverEffectComponent())

        let bounds = entity.visualBounds(relativeTo: entity)
        entity.components.set(CollisionComponent(
            shapes: [
                .generateBox(size: bounds.extents)
                    .offsetBy(translation: bounds.center)
            ]
        ))
    }
}
