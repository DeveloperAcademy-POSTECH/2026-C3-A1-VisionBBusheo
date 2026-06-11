//
//  PanelAttachmentView.swift
//  OVO
//
//  Created by Saerom on 5/29/26.
//

import SwiftUI
import RealityKit
import RealityKitContent

struct PanelAttachmentView: View {
    @Environment(AppModel.self) private var appModel
    let sceneCoordinator: RealitySceneCoordinator
    let islandController: FloatingIslandController
    @State private var dragStartIslandPos: SIMD3<Float>?
    
    var body: some View {
        RealityView { content, attachments in
            // mixed 공중섬 구성.
            // TODO(IslandRefactor): mixed_house와 full_sign은 기능적으로 같은 공중섬 역할이다.
            // 현재는 별도 모델 에셋을 공통 IslandVisualRoot 아래에 올리고,
            // mixed/full 전환 시 active island model만 mixed_house <-> full_sign으로 교체한다.
            islandController.configureMixedRoot(at: appModel.islandPosition)
            content.add(islandController.rootEntity)

            if SceneConfig.shouldUseUnifiedFloatingIslandModels,
               let mixedIsland = await loadIslandModel(named: SceneConfig.mixedIslandModelName),
               let fullIsland = await loadIslandModel(named: SceneConfig.fullIslandModelName) {
                islandController.attachIslandModels(mixed: mixedIsland, full: fullIsland)
                startIslandBobbing(on: islandController.visualRoot)
            } else if let immersiveScene = await sceneCoordinator.loadImmersiveScene() {
                islandController.attachMixedScene(immersiveScene)
                startIslandBobbing(on: immersiveScene)
            }
            
            islandController.updateMode(isShowingFull: appModel.isShowingFull)
    
            // MARK: - 버튼 패널
            // TODO(IslandRefactor): 패널은 공중섬 옆에 항상 붙어야 하는 공통 UI다.
            // unified 공중섬 구조에서는 mixed/full 모두 islandRoot 위치를 기준으로 배치한다.
            if let controlPanel = attachments.entity(for: "control") {
                islandController.configureControlPanel(
                    controlPanel,
                    isShowingFull: appModel.isShowingFull
                )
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
            islandController.updateMode(isShowingFull: isFull)
        }
        .gesture(
            DragGesture()
                .targetedToEntity(where: .has(InputTargetComponent.self))
                .onChanged { value in
                    guard value.entity.name == SceneConfig.mixedIslandDragHandleName else { return }   // 손잡이만
                    
                    if dragStartIslandPos == nil {
                        dragStartIslandPos = islandController.rootEntity.position
                    }

                    let translation = value.convert(value.translation3D, from: .local, to: .scene)
                    let offset = SIMD3<Float>(Float(translation.x), Float(translation.y), Float(translation.z))
                    
                    islandController.updateMixedRootPosition(
                        (dragStartIslandPos ?? islandController.rootEntity.position) + offset
                    )
                    appModel.updateMixedIslandPosition(islandController.rootEntity.position)
                    islandController.updateControlPanelPosition()
                }
                .onEnded { _ in
                    dragStartIslandPos = nil
                }
        )
    }

    private func loadIslandModel(named name: String) async -> Entity? {
        guard let model = try? await Entity(named: name, in: realityKitContentBundle) else {
            print("공중섬 모델을 불러오지 못했습니다: \(name)")
            return nil
        }

        model.name = name
        model.position = .zero
        model.scale = SceneConfig.islandModelScale

        if name == SceneConfig.fullIslandModelName {
            model.transform.rotation = simd_quatf(
                angle: SceneConfig.fullIslandModelYaw,
                axis: [0, 1, 0]
            )
        }

        return model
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
