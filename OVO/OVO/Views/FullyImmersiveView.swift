//
//  FullyImmersiveView.swift
//  OVO
//
//  Created by Saerom on 5/31/26.
//

// test용 -> 이 코드는 못씀
// TODO: SkyDome.usdz 불러와서 fully immersive인 것처럼

import SwiftUI
import RealityKit
import RealityKitContent

struct FullyImmersiveView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismissImmersiveSpace) var dismissImmersiveSpace
    @Environment(\.openImmersiveSpace) var openImmersiveSpace
    
    var body: some View { // for test
        RealityView { content, attachments in
            guard let full = try? await Entity(
                named: "full",
                in: realityKitContentBundle
            ) else {
                print(".usdz load 실패")
                return
            }
            
            full.position = [0, 0, -1.0]
            content.add(full)

            // TODO: Fully immersive 공간에서도 OVO를 로드해 content에 추가하기.
            

            guard let sign = full.findEntity(named: SceneConfig.fullyImmersiveSignName
            ) else {
                print("이정표 못찾음")
                return
            }
            let sign_pos = sign.position // SIMD3<Float>(-1.0736122, 0.7349169, 2.2088363)
            print("sign position: \(sign_pos)")
            
            
            if let controlPanel =  attachments.entity(for: "control") {
                controlPanel.position = [-1.45, 1.0, 2.0] // rotation을 적용하면 버튼이 안눌림
                controlPanel.orientation = simd_quatf (
                    angle: .pi * 0.8,
                    axis: [0, 1, 0]
                )
//                full.addChild(controlPanel) // 왜 sign에 attach하면 안보임?
                let panelRoot = Entity()
                    panelRoot.position = [-1.45, 1.0, 2.0]
                    panelRoot.orientation = simd_quatf(
                        angle: 0,
                        axis: [0, 1, 0]
                    )

                    controlPanel.position = .zero
                    panelRoot.addChild(controlPanel)
                    full.addChild(panelRoot)
                
            }
            
        } attachments: {
            Attachment(id: "control") {
                ControlPanelView(sceneCoordinator: nil)
                    .environment(model)
            } // Attachment
        }
    }
}

#Preview {
    FullyImmersiveView()
}
