import SwiftUI

struct DebugConsoleView: View {
    let sceneCoordinator: RealitySceneCoordinator?

    @State private var selectedStep: DebugMoveStep = .small

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Button {
                sceneCoordinator?.resetCharacterPosition()
            } label: {
                Label("OVO 위치 리셋", systemImage: "arrow.counterclockwise")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(sceneCoordinator == nil)

            Picker("이동 거리", selection: $selectedStep) {
                ForEach(DebugMoveStep.allCases, id: \.self) { step in
                    Text(step.title).tag(step)
                }
            }
            .pickerStyle(.segmented)

            HStack(alignment: .center, spacing: 20) {
                VStack(spacing: 8) {
                    Button {
                        glide(by: [0, 0, -selectedStep.distance])
                    } label: {
                        Image(systemName: "arrow.up")
                    }

                    HStack(spacing: 8) {
                        Button {
                            glide(by: [-selectedStep.distance, 0, 0])
                        } label: {
                            Image(systemName: "arrow.left")
                        }

                        Button {
                            glide(by: [selectedStep.distance, 0, 0])
                        } label: {
                            Image(systemName: "arrow.right")
                        }
                    }

                    Button {
                        glide(by: [0, 0, selectedStep.distance])
                    } label: {
                        Image(systemName: "arrow.down")
                    }
                }

                VStack(spacing: 8) {
                    Button {
                        glide(by: [0, selectedStep.distance, 0])
                    } label: {
                        Label("위", systemImage: "arrow.up.circle")
                    }

                    Button {
                        glide(by: [0, -selectedStep.distance, 0])
                    } label: {
                        Label("아래", systemImage: "arrow.down.circle")
                    }
                }
            }
            .font(.title3)
            .buttonStyle(.bordered)
            .controlSize(.large)
            .disabled(sceneCoordinator == nil)
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
    }

    private func glide(by offset: SIMD3<Float>) {
        sceneCoordinator?.playGlide(by: offset)
    }
}

private enum DebugMoveStep: CaseIterable {
    case small
    case medium
    case large

    var title: String {
        switch self {
        case .small:
            "1"
        case .medium:
            "2"
        case .large:
            "3"
        }
    }

    var distance: Float {
        switch self {
        case .small:
            0.3
        case .medium:
            0.6
        case .large:
            1.0
        }
    }
}

#Preview(windowStyle: .automatic) {
    DebugConsoleView(sceneCoordinator: nil)
}
