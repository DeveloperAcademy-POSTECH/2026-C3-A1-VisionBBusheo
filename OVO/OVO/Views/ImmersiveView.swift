import SwiftUI
import RealityKit
import RealityKitContent


struct ImmersiveView: View {

    @Environment(AppModel.self) private var appModel
    
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    
    @State private var sceneCoordinator = RealitySceneCoordinator()
    @State private var islandController = FloatingIslandController()
    @State private var worldPositionProvider = WorldPositionProvider()
    
    @State private var fullHouse: Entity?
    @State private var permissionNoticeEntity: Entity?
    @State private var hasEnteredImmersiveView = false
    
    private let permissionNoticeAttachmentID = "permissionNoticeAttachment"
    
    var body: some View {
        ZStack {
            RealityView { content, attachments in
                    await sceneCoordinator.setup(content: content, appModel: appModel)

                    if let house = try? await Entity(named: SceneConfig.fullSceneName, in: realityKitContentBundle) {
                        house.position = SceneConfig.fullScenePosition
                        house.components.set(OpacityComponent(opacity: 0))
                        content.add(house) // 트리에는 미리 추가
                        
                        // MARK: - loading이 무거워 main thread 막아 매끄럽지 않음?
                        fullHouse = house
                        

                        if let sign = house.findEntity(named: SceneConfig.fullyImmersiveSignName) {
                            islandController.configureFullSign(sign)
                            
                        }
                        
                        Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(200))
                            house.components.set(OpacityComponent(opacity: 0))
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
                    let showingFull = appModel.immersionLevel == .full
                    
                    if showingFull {
                        if !appModel.didPositionFullScene {                  // ← 진입 시 1회만
                            appModel.didPositionFullScene = true
                            worldPositionProvider.reposition(
                                house,
                                defaultPosition: SceneConfig.fullScenePosition
                            )
                        }
                        house.fadeOpacity(to: 1, duration: 0.5)
                        sceneCoordinator.setupSceneAudio(in: house, appModel: appModel)
                    } else {
                        appModel.didPositionFullScene = false               // ← 나갈 때 리셋
                        sceneCoordinator.stopSceneAudio()
                        house.fadeOpacity(to: 0, duration: 0.6)
                    }

                    
                    islandController.updateMode(isShowingFull: showingFull)
                    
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
            FloatingIslandAttachmentView(
                sceneCoordinator: sceneCoordinator,
                islandController: islandController
            )
                .environment(appModel)
            
        } // ZStack
        .onAppear {
            appModel.isShowingFull = false
            appModel.enterImmersiveExperience()
            hasEnteredImmersiveView = true
            Task { await worldPositionProvider.start() } /// Head Tracking
        }
        .onChange(of: appModel.isShowingFull) { _, isShowingFull in
            guard hasEnteredImmersiveView else {  return  }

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
