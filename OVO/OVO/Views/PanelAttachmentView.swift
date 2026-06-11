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
    
    var body: some View {
        RealityView { content, attachments in
            guard let immersiveScene = await sceneCoordinator.loadImmersiveScene() else { return }
            
            // mixed 공중섬 구성.
            // TODO(IslandRefactor): mixed_house와 full_sign은 기능적으로 같은 공중섬 역할이다.
            // 현재는 mixed_house가 mixed 씬 루트 아래에 있고, full_sign은 full 씬 루트 아래에 있어
            // 드래그, 패널 위치, 표시 전환 로직이 mixed/full로 나뉘어 있다.
            // 다음 리팩토링에서는 FloatingIslandController 같은 공통 계층으로 위치/드래그/패널을 통합하고,
            // mixed/full 전환 시 active island model만 mixed_house <-> full_sign으로 교체하는 구조를 목표로 한다.
            let islandRootEntity = Entity()
            islandRootEntity.name = SceneConfig.islandRootEntityName
            islandRootEntity.position = appModel.islandPosition

            var billboard = BillboardComponent()
            billboard.blendFactor = 0.5
            islandRootEntity.components.set(billboard)

            content.add(islandRootEntity)
            islandRootEntity.addChild(immersiveScene)
            startIslandBobbing(on: immersiveScene)
            
            islandScene = immersiveScene // 빈 entity가 아니라 실제 보이는 모델을 저장하고
            islandRoot = islandRootEntity
            
            immersiveScene.isEnabled = !appModel.isShowingFull // immersiveScene을 직접 숨김
            
            
            // MARK: - 섬 아래쪽에 드래그 손잡이 추가
            let handle = Entity()
                handle.name = SceneConfig.mixedIslandDragHandleName
                handle.position = SceneConfig.mixedIslandDragHandlePosition
                handle.components.set(InputTargetComponent())
                handle.components.set(CollisionComponent(
                    shapes: [.generateBox(size: SceneConfig.mixedIslandDragHandleCollisionSize)]
                ))
                islandRootEntity.addChild(handle)
            
    
            // MARK: - 버튼 패널
            // TODO(IslandRefactor): 패널은 공중섬 옆에 항상 붙어야 하는 공통 UI다.
            // 현재 mixed에서는 islandRoot 위치를 기준으로 배치하고, full에서는 appModel.fullPanelPosition을 사용한다.
            // 공통 IslandRoot/PanelAnchor가 생기면 panel.position 계산을 하나로 합친다.
            if let controlPanel = attachments.entity(for: "control") {
                controlPanelEntity = controlPanel
                if appModel.isShowingFull {
                    if let pos = appModel.fullPanelPosition {
                        controlPanel.position = pos
                    }
                } else {
                    controlPanel.position = FloatingIslandPlacement.mixedPanelPosition(
                        for: appModel.islandPosition
                    )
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
                    controlPanelEntity?.position = FloatingIslandPlacement.mixedPanelPosition(
                        for: root.position
                    )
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
                    guard value.entity.name == SceneConfig.mixedIslandDragHandleName else { return }   // 손잡이만
                    guard let root = islandRoot else { return }
                    
                    if dragStartIslandPos == nil {
                        dragStartIslandPos = root.position
                    }

                    let translation = value.convert(value.translation3D, from: .local, to: .scene)
                    let offset = SIMD3<Float>(Float(translation.x), Float(translation.y), Float(translation.z))
                    
                    root.position = (dragStartIslandPos ?? root.position) + offset
                    appModel.updateMixedIslandPosition(root.position)
                    controlPanelEntity?.position = FloatingIslandPlacement.mixedPanelPosition(
                        for: root.position
                    )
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
