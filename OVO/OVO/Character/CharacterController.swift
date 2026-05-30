import RealityKit
import SwiftUI
import simd

@MainActor
final class CharacterController {

    // MARK: - Properties

    private var character: Entity?

    private var currentState: CharacterState = .idle

    // 공전 / 둥둥 애니메이션용 Entity
    private var orbitPivot: Entity?
    private var bobbingPivot: Entity?

    // 공전 애니메이션 컨트롤러
    // pause / resume을 위해 저장함
    private var orbitController: AnimationPlaybackController?

    // 현재 공전 중인지 여부
    private var isOrbiting = false


    // MARK: - Public Methods

    // coordinator에서 캐릭터 연결
    func connect(
//        to character: Entity,
        content: RealityViewContent,
        attachments: RealityViewAttachments // 추가
    ) {
//        self.character = character
//
//        setupCharacterRig(
//            character: character,
//            content: content,
//            attachments: attachments
//        )
    }

    // coordinator에서 전달받는 이벤트
    func handle(_ trigger: CharacterReactionTrigger) {
        switch trigger {
        case .touchedByHand:
            transition(to: .touched)

        case .releasedByHand:
            transition(to: .idle)

        case .openPalmUpPresented(let hand):
            transition(to: .movingToHand(hand))
        }
    }

    // coordinator에서 전달 받은 tap 이벤트 관리
    func handleTap(on entity: Entity) {
        guard entity.name == SceneConfig.controlCubeName else {
            return
        }

        toggleOrbit()
    }


    // MARK: - State

    private func transition(to newState: CharacterState) {
        guard currentState != newState else {
            return
        }

        currentState = newState

        switch newState {
        case .idle:
            play(.idle)

        case .touched:
            play(.touched)

        case .movingToHand:
            play(.climbOnHand)

            // 캐릭터가 손 위로 올라가는 이동 구현
            print("캐릭터 손 위 이동 상태 진입")
        }
    }

    private func play(_ animation: CharacterAnimationName) {
        guard let character else {
            print("CharacterController: character가 연결되지 않았습니다.")
            return
        }

        print("애니메이션 재생 요청:", animation.rawValue)
        print("연결된 캐릭터:", character.name)

        // TODO: 애니메이션 clip 재생 (하게 되나...?)
        //
        // 예시 방향:
        // 1. character.availableAnimations에서 animation.rawValue에 해당하는 clip 찾기
        // 2. character.playAnimation(...)
        //
        // 지금은 공전 / 둥둥 이동과 상태 전환 구조만 연결해둔 상태
    }


    // MARK: - Character Rig

    private func setupCharacterRig(
        character: Entity,
        content: RealityViewContent,
        attachments: RealityViewAttachments
    ) {
        // 1. 클릭용 control cube 생성 -> 섬으로 구현 시 coordinator에서 생성하게 되는 게 나을지도
        let controlCube = makeControlCube()
        
        // attachment
        attachControlPanel(
            to: controlCube,
            attachments: attachments
        )
        
        content.add(controlCube)

        // 2. 공전용 중심축 (Orbit Pivot) 생성
        let orbitPivot = Entity()
        orbitPivot.name = "OrbitPivot"
        orbitPivot.position = SceneConfig.orbitCenter
        content.add(orbitPivot)

        self.orbitPivot = orbitPivot

        // 3. 위아래 둥둥 움직임용 pivot 생성
        let bobbingPivot = Entity()
        bobbingPivot.name = "BobbingPivot"

        // orbitPivot 기준으로 옆으로 떨어진 위치
        // 이 값이 공전 반지름 역할을 함
        bobbingPivot.position = [
            SceneConfig.orbitRadius,
            0,
            0
        ]

        orbitPivot.addChild(bobbingPivot)
        self.bobbingPivot = bobbingPivot

        // 4. 기존 character Entity를 bobbingPivot 아래로 이동
        // RealitySceneCoordinator가 이미 찾은 character를 그대로 사용함.
        character.name = SceneConfig.characterEntityName
        character.scale = SceneConfig.characterScale

        // 기존 부모에서 떼어내고 bobbingPivot의 자식으로 재배치
        character.removeFromParent()
        character.position = .zero
        bobbingPivot.addChild(character)

        // 5. 캐릭터가 항상 위아래로 둥둥 움직이도록 설정
        startBobbingAnimation(on: bobbingPivot)
    }

    private func makeControlCube() -> ModelEntity {
        let cube = ModelEntity(
            mesh: .generateBox(size: SceneConfig.controlCubeSize),
            materials: [
                SimpleMaterial(color: .blue, isMetallic: true)
            ]
        )

        cube.name = SceneConfig.controlCubeName
        cube.position = SceneConfig.orbitCenter

        // SpatialTapGesture가 이 Entity를 대상으로 잡을 수 있도록 설정
        cube.components.set(
            CollisionComponent(
                shapes: [
                    .generateBox(
                        size: [
                            SceneConfig.controlCubeSize,
                            SceneConfig.controlCubeSize,
                            SceneConfig.controlCubeSize
                        ]
                    )
                ]
            )
        )

        cube.components.set(InputTargetComponent())
        cube.components.set(HoverEffectComponent())

        return cube
    }
    
    // MARK: - View Attachment
    private func attachControlPanel(
        to controlCube: Entity,
        attachments: RealityViewAttachments

    ) {
        guard let controlPanel = attachments.entity(for: "control") else {
            print("attachment 못찾음")
            return
        }

        controlPanel.position = [0.2, 0, 0] // 위치 다시?
        controlCube.addChild(controlPanel)

        print("attachment 완")

    }
    
    // MARK: - Bobbing Animation

    private func startBobbingAnimation(on bobbingPivot: Entity) {
        var bobbingAnimation = FromToByAnimation<Transform>(
            name: "bobbing",
            from: .init(
                translation: [
                    SceneConfig.orbitRadius,
                    -0.1,
                    0
                ]
            ),
            to: .init(
                translation: [
                    SceneConfig.orbitRadius,
                    0.1,
                    0
                ]
            ),
            duration: 1.2,
            timing: .easeInOut,
            bindTarget: .transform
        )

        bobbingAnimation.repeatMode = .autoReverse

        guard let resource = try? AnimationResource.generate(
            with: bobbingAnimation
        ) else {
            print("둥둥 애니메이션 생성 실패")
            return
        }

        bobbingPivot.playAnimation(resource)

        print("둥둥 애니메이션 시작")
    }


    // MARK: - Orbit Animation

    private func toggleOrbit() {
        guard let pivot = orbitPivot else {
            print("orbitPivot이 아직 준비되지 않았습니다.")
            return
        }

        if isOrbiting {
            orbitController?.pause()
            isOrbiting = false

            print("⏸️ 공전 일시정지")
        } else {
            if let controller = orbitController {
                controller.resume()
                isOrbiting = true

                print("▶️ 공전 이어서 재생")
            } else {
                startOrbitAnimation(on: pivot)
            }
        }
    }

    private func startOrbitAnimation(on pivot: Entity) {
        let center = SceneConfig.orbitCenter

        let q1 = simd_quatf(angle: 0, axis: [0, -1, 0])
        let q2 = simd_quatf(angle: .pi / 2, axis: [0, -1, 0])
        let q3 = simd_quatf(angle: .pi, axis: [0, -1, 0])
        let q4 = simd_quatf(angle: .pi * 1.5, axis: [0, -1, 0])
        let q5 = simd_quatf(angle: .pi * 2, axis: [0, -1, 0])

        let animation1 = makeOrbitSegment(
            name: "orbit_1",
            from: q1,
            to: q2,
            center: center
        )

        let animation2 = makeOrbitSegment(
            name: "orbit_2",
            from: q2,
            to: q3,
            center: center
        )

        let animation3 = makeOrbitSegment(
            name: "orbit_3",
            from: q3,
            to: q4,
            center: center
        )

        let animation4 = makeOrbitSegment(
            name: "orbit_4",
            from: q4,
            to: q5,
            center: center
        )

        guard
            let resource1 = try? AnimationResource.generate(with: animation1),
            let resource2 = try? AnimationResource.generate(with: animation2),
            let resource3 = try? AnimationResource.generate(with: animation3),
            let resource4 = try? AnimationResource.generate(with: animation4),
            let sequence = try? AnimationResource.sequence(
                with: [
                    resource1,
                    resource2,
                    resource3,
                    resource4
                ]
            )
        else {
            print("공전 애니메이션 생성 실패")
            return
        }

        orbitController = pivot.playAnimation(sequence.repeat())
        isOrbiting = true

        print("🚀 공전 최초 시작")
    }

    private func makeOrbitSegment(
        name: String,
        from startRotation: simd_quatf,
        to endRotation: simd_quatf,
        center: SIMD3<Float>
    ) -> FromToByAnimation<Transform> {
        FromToByAnimation<Transform>(
            name: name,
            from: .init(
                scale: .init(repeating: 1),
                rotation: startRotation,
                translation: center
            ),
            to: .init(
                scale: .init(repeating: 1),
                rotation: endRotation,
                translation: center
            ),
            duration: 1.0,
            timing: .linear,
            bindTarget: .transform
        )
    }
}
