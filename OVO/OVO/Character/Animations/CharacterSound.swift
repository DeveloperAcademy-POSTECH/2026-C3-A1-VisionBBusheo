import Foundation
import RealityKit

extension CharacterController {
    private static let soundEffectGainOffset: Audio.Decibel = -5

    private static let glideStartSoundNames = [
        "ovo_sound1.1.mp3",
        "ovo_sound2.1.mp3",
        "ovo_sound3.1.mp3"
    ]

    private static let touchStartSoundNames = [
        "ovo_sound1.mp3",
        "ovo_sound2.mp3",
        "ovo_sound3.mp3"
    ]

    private static let appearSoundNames = [
        "ovo_appear0.mp3"
    ]

    private static let fullImmersionSoundNames = [
        "OVO_Full1.wav"
    ]

    private static let mixedImmersionSoundNames = [
        "OVO_Full2.wav"
    ]

    func playRandomGlideStartSound() {
        playRandomCharacterSound(
            from: Self.glideStartSoundNames,
            label: "glide 시작음"
        )
    }

    func playRandomTouchStartSound() {
        playRandomCharacterSound(
            from: Self.touchStartSoundNames,
            label: "touch 시작음"
        )
    }

    func playAppearSound() {
        playRandomCharacterSound(
            from: Self.appearSoundNames,
            label: "appear 시작음"
        )
    }

    func playImmersionTransitionSound(isShowingFull: Bool) {
        playRandomCharacterSound(
            from: isShowingFull
                ? Self.fullImmersionSoundNames
                : Self.mixedImmersionSoundNames,
            label: isShowingFull
                ? "full 전환음"
                : "mixed 전환음"
        )
    }

    func playYaruActionSound(from soundNames: [String], label: String) {
        playRandomCharacterSound(
            from: soundNames,
            label: "\(label) 액션음"
        )
    }

    private func playRandomCharacterSound(
        from soundNames: [String],
        label: String
    ) {
        guard soundEffectVolume > 0 else {
            print("[Sound]: \(label) 볼륨이 0이라 재생하지 않습니다.")
            return
        }

        guard let character else {
            print("[Sound]: character가 연결되지 않아 \(label)을 재생할 수 없습니다.")
            return
        }

        guard let soundName = soundNames.randomElement() else {
            return
        }

        Task { @MainActor in
            do {
                guard self.soundEffectVolume > 0 else {
                    print("[Sound]: \(label) 볼륨이 0이라 재생하지 않습니다.")
                    return
                }

                let resource = try await AudioFileResource(
                    named: soundName,
                    configuration: .init(shouldLoop: false)
                )
                let controller = character.prepareAudio(resource)
                controller.gain = self.soundEffectGain
                controller.play()
                print("[Sound]: \(label) 재생 \(soundName)")
            } catch {
                print("[Sound]: \(label) 로드 실패 \(soundName) - \(error.localizedDescription)")
            }
        }
    }

    private var soundEffectGain: Audio.Decibel {
        let normalizedVolume = max(soundEffectVolume / 100, 0.0001)
        return (20 * log10(normalizedVolume)) + Self.soundEffectGainOffset
    }
}
