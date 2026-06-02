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
            
            // MARK: go to mixed
//            if let exitButton = attachments.entity(for: "exit") {
//                    exitButton.position = [0, 1.2, -1.0]  // 눈높이 앞쪽
//                    content.add(exitButton)
//            }
            
            // MARK: 이정표를 따로 findEntity로 찾아서 불러와야 함
            guard let sign = full.findEntity(named: SceneConfig.fullyImmersiveSignName
            ) else {
                print("이정표 못찾음")
                return
            }
            let sign_pos = sign.position // [1.5, 0.7, -0.4]
//            print(sign_pos)
            
            
            if let controlPanel =  attachments.entity(for: "control") {
                controlPanel.position = [2.0, 0.9, -0.4]
                full.addChild(controlPanel) // full이 아니라 이정표에다 attach 해야 함
            }
            
        } attachments: {
            Attachment(id: "control") { // 여기에 attachment 붙이면 됨
//                Button {
//                    Task {
//                        await dismissImmersiveSpace()
//                        await openImmersiveSpace(id: model.immersiveSpaceID)
//                        model.selectedMode = nil
//                    }
//                } label: {
//                    Label("exit", systemImage: "photo" )
//                }
//                .toggleStyle(.button)
//                .buttonStyle(.borderless)
//                .labelStyle(.iconOnly)
//                .padding(12)
//                .glassBackgroundEffect(in: .rect(cornerRadius: 50))
                ControlPanelView()
                    .environment(model)
            } // Attachment
        }
    }
}

#Preview {
    FullyImmersiveView()
}
