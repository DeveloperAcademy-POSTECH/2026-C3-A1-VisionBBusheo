//
//  PanelAttachmentView.swift
//  OVO
//
//  Created by Saerom on 5/29/26.
//

import SwiftUI
import RealityKit

struct PanelAttachmentView: View {
    @Environment(AppModel.self) private var appModel
    let sceneCoordinator: RealitySceneCoordinator
    @State private var islandScene: Entity?
    @State private var islandRoot: Entity? // 드래그 시 이동 대상
    @State private var dragStartIslandPos: SIMD3<Float>?
    
    
    /// isShowingFull에 따라 버튼의 위치를 다르게 띄우기 위해서
    @State private var controlPanelEntity: Entity?
    private let panelOffset = SIMD3<Float>(0.6, 0, 0)
    
    var body: some View {
        RealityView { content, attachments in
            guard let immersiveScene = await sceneCoordinator.loadImmersiveScene() else { return }
            
            // mixed
            let islandRootEntity = Entity()
//            islandRootEntity.name = SceneConfig.islandRootEntityName
            islandRootEntity.position = appModel.islandPosition

            var billboard = BillboardComponent()
            billboard.blendFactor = 0.5
            islandRootEntity.components.set(billboard)

            content.add(islandRootEntity)
            islandRootEntity.addChild(immersiveScene)
            startIslandBobbing(on: immersiveScene)
            
            // 호버 이펙트 추가
            immersiveScene.components.set(InputTargetComponent())
            immersiveScene.components.set(HoverEffectComponent())
            // 섬 모델의 visualBounds를 기반으로 콜리전 생성
            let bounds = immersiveScene.visualBounds(relativeTo: immersiveScene)
            immersiveScene.components.set(CollisionComponent(shapes: [.generateBox(size: bounds.extents).offsetBy(translation: bounds.center)]))
            
            islandScene = immersiveScene // 빈 entity가 아니라 실제 보이는 모델을 저장하고
            islandRoot = islandRootEntity
            
            immersiveScene.isEnabled = !appModel.isShowingFull // immersiveScene을 직접 숨김
            
            
            // MARK: - 섬 아래쪽에 드래그 손잡이 추가
            let handle = ModelEntity(
                mesh: .generateBox(size: [0.3, 0.15, 0.2]),
                materials: [SimpleMaterial(color: .white.withAlphaComponent(0.3), isMetallic: false)]
            )
                handle.name = "islandDragHandle"
                handle.position = SIMD3<Float>(0, -0.05, 0.15)   // 섬 중심 아래보다 살짝 앞쪽
                handle.components.set(InputTargetComponent())
                handle.components.set(HoverEffectComponent())
                handle.components.set(CollisionComponent(
                    shapes: [.generateBox(size: SIMD3<Float>(0.3, 0.15, 0.2))]  // 납작한 박스 영역
                ))
                islandRootEntity.addChild(handle)
            
    
            // MARK: - 버튼 패널
            if let controlPanel = attachments.entity(for: "control") {
                controlPanelEntity = controlPanel
                if appModel.isShowingFull {
                    if let pos = appModel.fullPanelPosition {
                        controlPanel.position = pos
                    }
                } else {
                    controlPanel.position = appModel.islandPosition + panelOffset
                }
                content.add(controlPanel)
            }
        }
        attachments: {
            Attachment(id: "control") {
                ControlPanelView(sceneCoordinator: sceneCoordinator)
                    .environment(appModel)
            }
        } // attachments
        .onChange(of: appModel.isShowingFull) { _, isFull in
            islandScene?.isEnabled = !isFull
            if isFull {
                if let pos = appModel.fullPanelPosition {
                    controlPanelEntity?.position = pos
                }
            } else {
                if let root = islandRoot {
                    controlPanelEntity?.position = root.position + panelOffset
                }
            }
        }
        .onChange(of: appModel.fullPanelPosition) { _, newPos in
            guard appModel.isShowingFull else { return }
            guard let pos = newPos else { return }
            controlPanelEntity?.position = pos
        }
        .gesture(
            DragGesture()
                .targetedToEntity(where: .has(InputTargetComponent.self))
                .onChanged { value in
                    guard !appModel.isShowingFull else { return }               // mixed에서만
                    guard value.entity.name == "islandDragHandle" else { return }   // 손잡이만
                    guard let root = islandRoot else { return }
                    
                    if dragStartIslandPos == nil {
                        dragStartIslandPos = root.position
                    }

                    let translation = value.convert(value.translation3D, from: .local, to: .scene)
                    let offset = SIMD3<Float>(Float(translation.x), Float(translation.y), Float(translation.z))
                    
                    root.position = (dragStartIslandPos ?? root.position) + offset
                    appModel.islandPosition = root.position
                    controlPanelEntity?.position = root.position + panelOffset
                }
                .onEnded { _ in
                    dragStartIslandPos = nil
                }
        )
    }

    private func startIslandBobbing(on island: Entity) {
        var bobbingAnimation = FromToByAnimation<Transform>(
            name: "islandBobbing",
            from: .init(
                scale: island.scale,
                rotation: island.transform.rotation,
                translation: [
                    0,
                    -SceneConfig.islandBobbingAmplitude,
                    0
                ]
            ),
            to: .init(
                scale: island.scale,
                rotation: island.transform.rotation,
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
            print("PanelAttachmentView: island bobbing animation resource 생성 실패")
            return
        }

        island.playAnimation(resource.repeat())
    }
}

//#Preview {
//    PanelAttachmentView()
//}
