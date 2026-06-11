import SwiftUI
import RealityKit
import RealityKitContent


struct ImmersiveView: View {

    @Environment(AppModel.self) private var appModel
    
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    
    @State private var sceneCoordinator = RealitySceneCoordinator()
    @State private var islandController = FloatingIslandController()
    @State private var fullHouse: Entity?
    @State private var permissionNoticeEntity: Entity?
    @State private var hasEnteredImmersiveView = false
    @State private var dragStartHandlePos: SIMD3<Float>?
    @State private var dragStartSignPos: SIMD3<Float>?
    
    private let permissionNoticeAttachmentID = "permissionNoticeAttachment"
    
    var body: some View {
        ZStack {
            RealityView { content, attachments in
                    await sceneCoordinator.setup(content: content, appModel: appModel)
                    /// full_house 미리 로드해두고, 처음엔 추가하지 않음
                    if let house = try? await Entity(named: SceneConfig.fullSceneName, in: realityKitContentBundle) {
                        house.position = SceneConfig.fullScenePosition
                        fullHouse = house
                        

                        if let sign = house.findEntity(named: SceneConfig.fullyImmersiveSignName) {
                            islandController.configureFullSign(sign)
                            islandController.adoptFullSignIntoIslandVisualRootIfNeeded()
                        }
                    }
                    
                    if let noticeEntity = attachments.entity(for: permissionNoticeAttachmentID) {
                            noticeEntity.name = permissionNoticeAttachmentID
                            noticeEntity.position = [0, 1.35, -1.2]
                            noticeEntity.isEnabled = appModel.shouldShowPermissionNotice

                            content.add(noticeEntity)
                            permissionNoticeEntity = noticeEntity

                            print("🟣 Permission notice attachment added")
                        } else {
                            print("🔴 Permission notice attachment not found")
                    }
                
                } update: { content, attachments in
                    /// immersionStyle에 따라 full_house를 넣고 뻄
                    guard let house = fullHouse else {  return  }
                    
                    if appModel.isShowingFull {  /// fully immersive space
                        if house.parent == nil {
                            content.add(house)
                            /// Audio
                            sceneCoordinator.setupSceneAudio(in: house, appModel: appModel)
                            
                            /// full_sign은 아직 full 에셋 안에 그대로 두고, 핸들/패널 위치만 공통 컨트롤러가 관리한다.
                            if islandController.fullDragHandle.parent == nil,
                               let handle = islandController.prepareFullDragHandle() {
                                appModel.updateFullPanelPosition(forHandlePosition: handle.position)
                                content.add(handle)
                            }
                        }
                        
                    } else {
                        if house.parent != nil {
                            sceneCoordinator.stopSceneAudio()
                            house.removeFromParent()
                        }
                        // full에서 나오면 핸들도 제거
                        islandController.removeFullDragHandle()
                    }
                    
                    if let noticeEntity = permissionNoticeEntity {
                        noticeEntity.isEnabled = appModel.shouldShowPermissionNotice
                    }
                } attachments: {
                    Attachment(id: permissionNoticeAttachmentID) {
                        PermissionNoticeView(
                            onOpenSettings: {
                                appModel.shouldShowPermissionNotice = false
                                openAppSettings()
                            }
                        )
                        .glassBackgroundEffect()
                    }
            }
            // 여기서 섬 불러옴 loadImmersiveScene() -> SceneConfig.immersiveSceneNamed으로 찾음
            PanelAttachmentView(
                sceneCoordinator: sceneCoordinator,
                islandController: islandController
            )
                .environment(appModel)
            
        } // ZStack
        .gesture(
            DragGesture()
                .targetedToEntity(where: .has(InputTargetComponent.self))
                .onChanged { value in
                    guard appModel.isShowingFull else { return }
                    guard islandController.isFullDragHandle(value.entity) else { return }  // 핸들만
                    guard let signPosition = islandController.fullSignPosition() else { return }
                    
                    // 드래그 시작 시 위치 저장 (최초 1회)
                    if dragStartHandlePos == nil {
                        dragStartHandlePos = islandController.fullDragHandlePosition()
                        dragStartSignPos = signPosition
                    }

                    let translation = value.convert(value.translation3D, from: .local, to: .scene)
                    let offset = SIMD3<Float>(
                        Float(translation.x),
                        Float(translation.y),
                        Float(translation.z)
                    )

                    islandController.updateFullDrag(
                        handleStartPosition: dragStartHandlePos ?? islandController.fullDragHandlePosition(),
                        signStartPosition: dragStartSignPos ?? signPosition,
                        sceneOffset: offset
                    )

                    // 버튼도 따라가게
                    appModel.updateFullPanelPosition(
                        forHandlePosition: islandController.fullDragHandlePosition()
                    )
                }
                .onEnded { _ in
                    dragStartHandlePos = nil
                    dragStartSignPos = nil
                }
        )
        .onAppear {
            appModel.isShowingFull = false // 여기도 추가
            appModel.enterImmersiveExperience()
            hasEnteredImmersiveView = true
        }
        .onChange(of: appModel.isShowingFull) { _, isShowingFull in
            guard hasEnteredImmersiveView else {  return  }
            
            // 드래그 관련 상태 초기화
            dragStartHandlePos = nil
            dragStartSignPos = nil
            appModel.clearFullPanelPosition()   // 이전 드래그 위치

            sceneCoordinator.playImmersionTransitionSound(isShowingFull: isShowingFull)
        
        }
        
    }
    
    private func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else {
            return
        }

        openURL(url)
    }
}

#Preview(immersionStyle: .mixed) {
    ImmersiveView()
        .environment(AppModel())
}
