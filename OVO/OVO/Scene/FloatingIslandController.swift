import RealityKit

final class FloatingIslandController {
    private enum RootAttachmentOwner {
        case none
        case panelAttachmentRealityView
        case immersiveRealityView
    }

    let rootEntity = Entity()
    let visualRoot = Entity()
    let panelAnchor = Entity()
    let dragHandle = Entity()
    let fullDragHandle = Entity()

    private var mixedScene: Entity?
    private var controlPanel: Entity?
    private var fullSign: Entity?
    private var rootAttachmentOwner: RootAttachmentOwner = .none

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

    func markRootAttachedToPanelAttachmentRealityView() {
        rootAttachmentOwner = .panelAttachmentRealityView
    }

    func markRootAttachedToImmersiveRealityView() {
        rootAttachmentOwner = .immersiveRealityView
    }

    func attachMixedScene(_ scene: Entity) {
        mixedScene = scene
        visualRoot.addChild(scene)
    }

    func configureControlPanel(
        _ panel: Entity,
        isShowingFull: Bool,
        fullPanelPosition: SIMD3<Float>?
    ) {
        controlPanel = panel
        updateMode(isShowingFull: isShowingFull, fullPanelPosition: fullPanelPosition)
    }

    func updateMixedRootPosition(_ position: SIMD3<Float>) {
        rootEntity.position = position
    }

    func updateMode(isShowingFull: Bool, fullPanelPosition: SIMD3<Float>?) {
        mixedScene?.isEnabled = !isShowingFull
        updateControlPanelPosition(
            isShowingFull: isShowingFull,
            fullPanelPosition: fullPanelPosition
        )
    }

    func updateControlPanelPosition(
        isShowingFull: Bool,
        fullPanelPosition: SIMD3<Float>?
    ) {
        guard let controlPanel else { return }

        if isShowingFull {
            guard let fullPanelPosition else { return }
            controlPanel.position = fullPanelPosition
        } else {
            controlPanel.position = mixedPanelPosition()
        }
    }

    func mixedPanelPosition() -> SIMD3<Float> {
        FloatingIslandPlacement.mixedPanelPosition(for: rootEntity.position)
    }

    func configureFullSign(_ sign: Entity) {
        fullSign = sign
    }

    @discardableResult
    func adoptFullSignIntoIslandVisualRootIfNeeded() -> Bool {
        guard SceneConfig.shouldAdoptFullSignIntoIslandVisualRoot else { return false }
        guard rootAttachmentOwner == .immersiveRealityView else {
            print("FloatingIslandController: full_sign adoption skipped because IslandRoot is not in ImmersiveView RealityView.")
            return false
        }
        guard let fullSign else { return false }
        guard fullSign.parent !== visualRoot else { return true }

        let worldTransform = fullSign.transformMatrix(relativeTo: nil)
        visualRoot.addChild(fullSign)
        fullSign.setTransformMatrix(worldTransform, relativeTo: nil)
        return true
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
