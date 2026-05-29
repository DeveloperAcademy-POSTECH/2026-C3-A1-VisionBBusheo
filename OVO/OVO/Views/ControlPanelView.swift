// MARK: 섬 옆에 붙일거 (toggle)

import SwiftUI

struct ControlPanelView: View {
    @Environment(AppModel.self) private var appmodel
    @Environment(\.openImmersiveSpace) var openImmersiveSpace
    @Environment(\.dismissImmersiveSpace) var dismissImmersiveSpace
    
    var body: some View {
        VStack(spacing: 17) {
            Toggle(isOn: Binding( // Fully로 진입해야 함
                    get: { appmodel.selectedMode == .full },
                    set: { appmodel.selectedMode = $0 ? .full : nil }
                )) {
                    Label("full", systemImage: "photo")
                }
                .onChange(of: appmodel.selectedMode) { _, newMode in
                    Task {
                        if newMode == .full {
                            await dismissImmersiveSpace()
                            await openImmersiveSpace(id: appmodel.fullSpaceID)
                        } else {
                            await dismissImmersiveSpace()
                            await openImmersiveSpace(id: appmodel.immersiveSpaceID)
                        }
                    }
                }
            
                Toggle(isOn: Binding(
                    get: { appmodel.selectedMode == .info },
                    set: { appmodel.selectedMode = $0 ? .info : nil }
                )) {
                    Label("question", systemImage: "questionmark")
                }
                
                Toggle(isOn: Binding(
                    get: { appmodel.selectedMode == .setting },
                    set: { appmodel.selectedMode = $0 ? .setting : nil }
                )) {
                    Label("gear", systemImage: "gearshape.fill")
                }
        } // VStack
        .toggleStyle(.button)
        .buttonStyle(.borderless)
        .labelStyle(.iconOnly)
        .padding(12)
        .glassBackgroundEffect(in: .rect(cornerRadius: 50)) // toggle 뒷배경
    }
}



#Preview {
    ControlPanelView()
}
