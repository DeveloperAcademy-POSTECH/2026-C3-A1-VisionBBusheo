import RealityKit

final class FloatingIslandController {
    let rootEntity = Entity()
    let visualRoot = Entity()
    let panelAnchor = Entity()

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

        rootEntity.addChild(visualRoot)
        rootEntity.addChild(panelAnchor)
    }

    func configureRoot(at position: SIMD3<Float>) {
        rootEntity.position = clampedRootPosition(position)

        var billboard = BillboardComponent()
        billboard.blendFactor = 0.5
        rootEntity.components.set(billboard)
    }

    @discardableResult
    func attachIslandModels(mixed: Entity, full: Entity, isShowingFull: Bool) -> Bool {
        guard !hasIslandModels else { return false }

        mixedIslandModel = mixed
        fullIslandModel = full

        configureHoverInteraction(for: mixed)
        configureHoverInteraction(for: full)

        // 초기 상태는 fade 없이 즉시 적용 (실제 mode 전환 때만 updateMode에서 fadeOpacity로 부드럽게 전환)
        mixed.components.set(OpacityComponent(opacity: isShowingFull ? 0 : 1))
        full.components.set(OpacityComponent(opacity: isShowingFull ? 1 : 0))
        setInteractive(mixed, isInteractive: !isShowingFull)
        setInteractive(full, isInteractive: isShowingFull)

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
        rootEntity.position = clampedRootPosition(position)
    }

    func updateMode(isShowingFull: Bool) {
        guard let mixedIslandModel, let fullIslandModel else { return }

        let showing = isShowingFull ? fullIslandModel : mixedIslandModel
        let hiding = isShowingFull ? mixedIslandModel : fullIslandModel

        /// house와 동일하게 isEnabled를 항상 true로 유지하고 opacity로만 표시 여부를 제어해,
        /// isEnabled 최초 토글 시점에 렌더링 리소스가 준비되며 생기는 깜빡임을 방지
        showing.fadeOpacity(to: 1, duration: 0.5)
        setInteractive(showing, isInteractive: true)

        hiding.fadeOpacity(to: 0, duration: 0.6)
        setInteractive(hiding, isInteractive: false)

        updateControlPanelPosition()
    }

    private func setInteractive(_ entity: Entity, isInteractive: Bool) {
        if isInteractive {
            entity.components.set(InputTargetComponent())
        } else {
            entity.components.remove(InputTargetComponent.self)
        }
    }
    
    func debugPrintState() { // for dubugging
        print("🏝 mixedIslandModel: \(String(describing: mixedIslandModel))")
        print("🏝 mixedIslandModel.isEnabled: \(mixedIslandModel?.isEnabled ?? false)")
        print("🏝 mixedIslandModel.parent: \(String(describing: mixedIslandModel?.parent))")
    }

    func updateControlPanelPosition() {
        guard let controlPanel else { return }
        controlPanel.position = panelPosition()
    }

    func isDragTarget(_ entity: Entity) -> Bool {
        entity == mixedIslandModel || entity == fullIslandModel
    }

    func panelPosition() -> SIMD3<Float> {
        FloatingIslandPlacement.panelPosition(for: rootEntity.position)
    }

    func configureFullSign(_ sign: Entity) {
        sign.isEnabled = false
    }

    private func clampedRootPosition(_ position: SIMD3<Float>) -> SIMD3<Float> {
        SIMD3<Float>(
            min(
                max(position.x, -SceneConfig.islandHorizontalLimitX),
                SceneConfig.islandHorizontalLimitX
            ),
            min(
                max(position.y, SceneConfig.islandMinimumHeight),
                SceneConfig.islandMaximumHeight
            ),
            min(
                max(position.z, -SceneConfig.islandHorizontalLimitZ),
                SceneConfig.islandHorizontalLimitZ
            )
        )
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
