import Foundation
import RealityKit

extension CharacterController {
    private static let glideStartSoundNames = [
        "ovo_sound1.1.mp3",
        "ovo_sound2.1.mp3",
        "ovo_sound3.1.mp3"
    ]

    func playRandomGlideStartSound() {
        guard let character else {
            print("[Sound]: character가 연결되지 않아 glide 시작음을 재생할 수 없습니다.")
            return
        }

        guard let soundName = Self.glideStartSoundNames.randomElement() else {
            return
        }

        Task { @MainActor in
            do {
                let resource = try await AudioFileResource(
                    named: soundName,
                    configuration: .init(shouldLoop: false)
                )
                character.playAudio(resource)
                print("[Sound]: glide 시작음 재생 \(soundName)")
            } catch {
                print("[Sound]: glide 시작음 로드 실패 \(soundName) - \(error.localizedDescription)")
            }
        }
    }
}
