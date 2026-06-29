import SwiftUI

struct DebugConsoleView: View {
    let sceneCoordinator: RealitySceneCoordinator?

    @State private var selectedStep: DebugMoveStep = .small
    @State private var selectedYaruAction: DebugYaruAction = .spin
    @State private var isSequenceTouching = false
    @State private var isSelectedActionTouching = false
    @State private var isPetting = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Button {
                    sceneCoordinator?.resetCharacterPosition()
                } label: {
                    Label("처음 위치에 다시 스폰", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(sceneCoordinator == nil)

                HStack(spacing: 8) {
                    Button {
                        toggleSequenceTouch()
                    } label: {
                        Label(
                            isSequenceTouching ? "Release" : "Touch",
                            systemImage: isSequenceTouching ? "hand.raised" : "hand.tap"
                        )
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.bordered)
                .disabled(sceneCoordinator == nil)

                HStack(spacing: 8) {
                    Picker("Yaru 액션", selection: $selectedYaruAction) {
                        ForEach(DebugYaruAction.allCases) { action in
                            Text(action.title).tag(action)
                        }
                    }
                    .pickerStyle(.menu)

                    Button {
                        toggleSelectedActionTouch()
                    } label: {
                        Label(
                            isSelectedActionTouching ? "Release" : "Touch",
                            systemImage: isSelectedActionTouching ? "hand.raised" : "hand.tap"
                        )
                    }

                    Button {
                        playSelectedYaruActionOnce()
                    } label: {
                        Label("1회 재생", systemImage: "play.fill")
                    }

                    Button {
                        togglePet()
                    } label: {
                        Label(
                            isPetting ? "손 떼기" : "Pet 하는 중",
                            systemImage: isPetting ? "hand.raised.slash.fill" : "hand.point.up.left.fill"
                        )
                    }
                }
                .disabled(sceneCoordinator == nil)

                Divider()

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

                Picker("이동 거리", selection: $selectedStep) {
                    ForEach(DebugMoveStep.allCases, id: \.self) { step in
                        Text(step.title).tag(step)
                    }
                }
                .pickerStyle(.segmented)
            }
            .padding(16)
        }
        .frame(maxHeight: 360)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
        .onAppear {
            updateAltTouchSoundMode()
        }
        .onChange(of: selectedStep) { _, _ in
            updateAltTouchSoundMode()
        }
    }

    private func glide(by offset: SIMD3<Float>) {
        sceneCoordinator?.playGlide(by: offset)
    }

    private func updateAltTouchSoundMode() {
        sceneCoordinator?.setAltTouchSoundEnabled(selectedStep == .large)
    }

    private func toggleSequenceTouch() {
        guard let sceneCoordinator else { return }

        if isSequenceTouching {
            sceneCoordinator.endTouchForDebug()
        } else {
            releaseSelectedActionTouchIfNeeded(using: sceneCoordinator)
            releasePetIfNeeded(using: sceneCoordinator)
            sceneCoordinator.beginTouchForDebug()
        }

        isSequenceTouching.toggle()
    }

    private func toggleSelectedActionTouch() {
        guard let sceneCoordinator else { return }

        if isSelectedActionTouching {
            sceneCoordinator.releaseTouchAnimationForDebug()
        } else {
            releaseSequenceTouchIfNeeded(using: sceneCoordinator)
            releasePetIfNeeded(using: sceneCoordinator)
            sceneCoordinator.playTouchAnimationForDebug(selectedYaruAction.touchAction)
        }

        isSelectedActionTouching.toggle()
    }

    private func playSelectedYaruActionOnce() {
        if selectedYaruAction == .passiveRandom {
            sceneCoordinator?.playRandomPassiveYaruActionForDebug()
        } else {
            sceneCoordinator?.playYaruActionForDebug(selectedYaruAction.action)
        }
    }

    private func togglePet() {
        guard let sceneCoordinator else { return }

        if isPetting {
            sceneCoordinator.endPettingForDebug()
        } else {
            releaseSequenceTouchIfNeeded(using: sceneCoordinator)
            releaseSelectedActionTouchIfNeeded(using: sceneCoordinator)
            sceneCoordinator.beginPettingForDebug()
        }

        isPetting.toggle()
    }

    private func releaseSequenceTouchIfNeeded(using sceneCoordinator: RealitySceneCoordinator) {
        guard isSequenceTouching else { return }

        sceneCoordinator.endTouchForDebug()
        isSequenceTouching = false
    }

    private func releaseSelectedActionTouchIfNeeded(using sceneCoordinator: RealitySceneCoordinator) {
        guard isSelectedActionTouching else { return }

        sceneCoordinator.releaseTouchAnimationForDebug()
        isSelectedActionTouching = false
    }

    private func releasePetIfNeeded(using sceneCoordinator: RealitySceneCoordinator) {
        guard isPetting else { return }

        sceneCoordinator.endPettingForDebug()
        isPetting = false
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

private enum DebugYaruAction: String, CaseIterable, Identifiable {
    case spin
    case jump
    case flip
    case headSpin
    case combo
    case angry
    case pulse
    case jumpSpin
    case passiveRandom
    case random

    var id: String { rawValue }

    var title: String {
        switch self {
        case .spin:
            "Spin"
        case .jump:
            "Jump"
        case .flip:
            "Flip"
        case .headSpin:
            "HeadSpin"
        case .combo:
            "Combo"
        case .angry:
            "Angry"
        case .pulse:
            "Pulse"
        case .jumpSpin:
            "JumpSpin"
        case .passiveRandom:
            "Passive Random"
        case .random:
            "Random"
        }
    }

    var action: YaruAction? {
        switch self {
        case .spin:
            .spin(direction: .clockwise)
        case .jump:
            .jump(height: AnimationConfig.yaruComboJumpHeight)
        case .flip:
            .flip(direction: .front)
        case .headSpin:
            .headSpin(direction: .clockwise)
        case .combo:
            .combo(direction: .counterClockwise, jumpHeight: nil)
        case .angry:
            .angry
        case .pulse:
            .pulse
        case .jumpSpin:
            .jumpSpin
        case .passiveRandom:
            YaruAction.randomPassiveAction()
        case .random:
            nil
        }
    }

    var touchAction: YaruAction? {
        switch self {
        case .passiveRandom:
            YaruAction.randomPassiveAction()
        default:
            action
        }
    }
}

#Preview(windowStyle: .automatic) {
    DebugConsoleView(sceneCoordinator: nil)
}
