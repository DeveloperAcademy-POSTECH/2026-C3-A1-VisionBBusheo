import SwiftUI
import RealityKit
import RealityKitContent


struct ImmersiveView: View {

    @Environment(AppModel.self) private var appModel
    
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    
    @State private var sceneCoordinator = RealitySceneCoordinator()
    @State private var fullHouse: Entity?
    @State private var permissionNoticeEntity: Entity?
    @State private var hasEnteredImmersiveView = false
    
    private let permissionNoticeAttachmentID = "permissionNoticeAttachment"
    
    var body: some View {
        ZStack {
            RealityView { content, attachments in
                    await sceneCoordinator.setup(content: content, appModel: appModel)
                    /// full_house 미리 로드해두고, 처음엔 추가하지 않음
                    if let house = try? await Entity(named: "full", in: realityKitContentBundle) {
                        house.position = [0, 0, -1.0]
                        fullHouse = house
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
                        if house.parent == nil { content.add(house) }
                        
                        /// 여기서 full_sign.usdc의 position을 찾음
                        guard let sign = house.findEntity(named: SceneConfig.fullyImmersiveSignName )
                        else {
                            print("이정표 못찾음")
                            return
                        }
                        let sign_pos = sign.position
                        /// sign position: SIMD3<Float>(0.90663147, 0.6492973, -1.8440472)
                        print("sign position: \(sign_pos)") /// [0.91, 0.65, -1.84]
                        
                    } else {
                        if house.parent != nil { house.removeFromParent() }
                    }
                    
                    /// PanelAttachmentView에서 섬을 불러오니까 이 안에선 당연히 못찾음
                    if let island = content.entities.first(where: { $0.name == SceneConfig.immersiveSceneName }) { // mixed에 띄워진 mixed.usda
                        island.isEnabled = !appModel.isShowingFull   // full 진입 시 섬 숨김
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
            PanelAttachmentView(sceneCoordinator: sceneCoordinator)
                .environment(appModel)
            
        }
        .onAppear {
            appModel.isShowingFull = false // 여기도 추가
            appModel.enterImmersiveExperience()
            hasEnteredImmersiveView = true
        }
        .onChange(of: appModel.isShowingFull) { _, isShowingFull in
            guard hasEnteredImmersiveView else {
                return
            }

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
