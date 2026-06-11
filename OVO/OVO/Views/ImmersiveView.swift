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
    @State private var signRoot: Entity?

    @State private var permissionNoticeEntity: Entity?
    @State private var hasEnteredImmersiveView = false

    @State private var dragStartSignPos: SIMD3<Float>?
    @State private var dragStartRootPos: SIMD3<Float>?
    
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
                            let root = Entity()
                            root.name = "signRoot"
                            root.position = sign.position
                            
                            var billboard = BillboardComponent()
                            billboard.blendFactor = 0.5
                            root.components.set(billboard)
                            
                            house.addChild(root)
                            root.addChild(sign)
                            sign.position = .zero
                            
                            // 호버 이펙트 추가
                            sign.components.set(InputTargetComponent())
                            sign.components.set(HoverEffectComponent())
                            let bounds = sign.visualBounds(relativeTo: sign)
                            sign.components.set(CollisionComponent(shapes: [.generateBox(size: bounds.extents).offsetBy(translation: bounds.center)]))
                            
                            signEntity = sign
                            signRoot = root
                            
                            startSignBobbing(on: sign)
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
                            
                            /// 이정표 월드 좌표에 맞춰 패널 초기 위치 설정
                            if appModel.fullPanelPosition == nil, let root = signRoot {
                                let worldPos = root.position(relativeTo: nil)
                                appModel.fullPanelPosition = worldPos + SIMD3<Float>(0.6, 0, 0)
                            }
                        }
                        
                    } else {
                        if house.parent != nil {
                            sceneCoordinator.stopSceneAudio()
                            house.removeFromParent()
                        }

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
            
        } // ZStack
        .gesture(
            DragGesture()
                .targetedToEntity(where: .has(InputTargetComponent.self))
                .onChanged { value in
                    guard appModel.isShowingFull else { return }
                    guard let sign = signEntity, value.entity == sign else { return }
                    guard let root = signRoot else { return }
                    
                    // 드래그 시작 시 위치 저장 (최초 1회)
                    if dragStartRootPos == nil {
                        dragStartRootPos = root.position
                    }

                    let translation = value.convert(value.translation3D, from: .local, to: .scene)
                    let offset = SIMD3<Float>(
                        Float(translation.x),
                        Float(translation.y),
                        Float(translation.z)
                    )

                    // 이정표 이동 (루트 이동)
                    let parentScale = root.parent?.scale(relativeTo: nil) ?? SIMD3<Float>(1, 1, 1)
                    root.position = (dragStartRootPos ?? root.position) + offset / parentScale

                    // 버튼도 따라가게 (이정표 월드 좌표 기준 우측 0.6m)
                    appModel.fullPanelPosition = root.position(relativeTo: nil) + SIMD3<Float>(0.6, 0, 0)
                }
                .onEnded { _ in
                    dragStartRootPos = nil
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
            dragStartRootPos = nil
            appModel.fullPanelPosition = nil   // 이전 드래그 위치 

            sceneCoordinator.playImmersionTransitionSound(isShowingFull: isShowingFull)
        
        }
        
    }
    
    private func startSignBobbing(on sign: Entity) {
        var bobbingAnimation = FromToByAnimation<Transform>(
            name: "signBobbing",
            from: .init(
                scale: sign.scale,
                rotation: sign.transform.rotation,
                translation: [
                    0,
                    -SceneConfig.islandBobbingAmplitude,
                    0
                ]
            ),
            to: .init(
                scale: sign.scale,
                rotation: sign.transform.rotation,
                translation: [
                    0,
                    SceneConfig.islandBobbingAmplitude,
                    0
                ]
            ),
            duration: SceneConfig.islandBobbingDuration,
            timing: .easeInOut,
            bindTarget: .transform
        )

        bobbingAnimation.repeatMode = .autoReverse

        guard let resource = try? AnimationResource.generate(with: bobbingAnimation) else {
            print("ImmersiveView: sign bobbing animation resource 생성 실패")
            return
        }

        sign.playAnimation(resource.repeat())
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
