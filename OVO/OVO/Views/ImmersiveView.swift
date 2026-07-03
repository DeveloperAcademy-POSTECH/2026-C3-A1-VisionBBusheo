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
    
    private let permissionNoticeAttachmentID = "permissionNoticeAttachment"
    
    var body: some View {
        ZStack {
            RealityView { content, attachments in
                    print("🟢 make closure fired")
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
                        house.fadeOpacity(to: 1, duration: 0.5)   // 배경 스르르 등장
                        sceneCoordinator.setupSceneAudio(in: house, appModel: appModel)
                    } else { // 이게 맞음
                        sceneCoordinator.stopSceneAudio()
                        house.fadeOpacity(to: 0, duration: 0.6)   // 배경 스르르 사라짐
                    }
//                    sceneCoordinator.debugPrintCharacterParent() // debugging
                    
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
            appModel.isShowingFull = false // 여기도 추가
            appModel.enterImmersiveExperience()
            hasEnteredImmersiveView = true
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
