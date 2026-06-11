import SwiftUI
import RealityKit
import RealityKitContent


struct ImmersiveView: View {

    @Environment(AppModel.self) private var appModel
    
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    
    @State private var sceneCoordinator = RealitySceneCoordinator()
    @State private var fullHouse: Entity?
    @State private var signEntity: Entity?
    @State private var signDragHandle: Entity?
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
                    if let house = try? await Entity(named: "full", in: realityKitContentBundle) {
                        house.position = [0, 0, -1.0]
                        fullHouse = house
                        

                        if let sign = house.findEntity(named: SceneConfig.fullyImmersiveSignName) {
                            signEntity = sign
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
                            
                            /// 이정표 월드 좌표에 드래그 핸들 생성 (한 번만)
                            // TODO(IslandRefactor): full_sign은 full 환경의 공중섬 역할이지만,
                            // 현재는 mixed 공중섬(islandRootEntity)과 별도 드래그/패널 위치 로직을 사용한다.
                            // 추후 공통 FloatingIslandRoot를 만들면 이 핸들은 mixed/full 공통 IslandDragHandle로 합친다.
                            if signDragHandle == nil, let sign = signEntity {
                                let worldPos = sign.position(relativeTo: nil)
                                
                                let handle = Entity()
                                handle.name = "signDragHandle"
                                handle.position = worldPos + SIMD3<Float>(0.3, 0, 0)
                                appModel.fullPanelPosition = handle.position + SIMD3<Float>(0.3, 0, 0)
                                handle.components.set(InputTargetComponent())
                                handle.components.set(CollisionComponent(
                                    shapes: [.generateBox(size: SIMD3<Float>(0.75, 1.5, 0.75))]  // 납작한 박스 영역
                                ))
                                content.add(handle)
                                Task { @MainActor in
                                        signDragHandle = handle
                                    }
                            }
                        }
                        
                    } else {
                        if house.parent != nil {
                            sceneCoordinator.stopSceneAudio()
                            house.removeFromParent()
                        }
                        // full에서 나오면 핸들도 제거
                        signDragHandle?.removeFromParent()
                        Task { @MainActor in
                            signDragHandle = nil
                        }
                    }
                    
                    /// PanelAttachmentView에서 섬을 불러오니까 이 안에선 당연히 못찾음
                    // TODO(IslandRefactor): mixed_house와 full_sign이 같은 공중섬 시스템이 되면
                    // ImmersiveView에서 다른 RealityView의 mixed 씬을 찾으려는 흐름 자체를 제거한다.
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
            
        } // ZStack
        .gesture(
            DragGesture()
                .targetedToEntity(where: .has(InputTargetComponent.self))
                .onChanged { value in
                    guard appModel.isShowingFull else { return }
                    guard value.entity == signDragHandle else { return }  // 핸들만
                    guard let handle = signDragHandle else { return }
                    guard let sign = signEntity else { return }
                    
                    // 드래그 시작 시 위치 저장 (최초 1회)
                    if dragStartHandlePos == nil {
                        dragStartHandlePos = handle.position
                        dragStartSignPos = sign.position
                    }

                    let translation = value.convert(value.translation3D, from: .local, to: .scene)
                    let offset = SIMD3<Float>(
                        Float(translation.x),
                        Float(translation.y),
                        Float(translation.z)
                    )

                    // 시작 위치 + 누적 이동량 (더하기가 아니라 대입)
                    handle.position = (dragStartHandlePos ?? handle.position) + offset

                    // 이정표도 스케일 보정해서 이동
                    let parentScale = sign.parent?.scale(relativeTo: nil) ?? SIMD3<Float>(1, 1, 1)
                    sign.position = (dragStartSignPos ?? sign.position) + offset / parentScale

                    // 버튼도 따라가게
                    appModel.fullPanelPosition = handle.position + SIMD3<Float>(0.3, 0, 0)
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
            appModel.fullPanelPosition = nil   // 이전 드래그 위치 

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
