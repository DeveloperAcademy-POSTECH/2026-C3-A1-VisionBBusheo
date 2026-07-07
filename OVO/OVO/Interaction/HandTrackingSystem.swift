// Hand Tracking 및 Marker 생성

import RealityKit
import UIKit
import ARKit

final class HandTrackingSystem {
    
    // MARK: - Properties
    // 핸드 트래킹 세션 유지용 변수
    private var trackingSession: SpatialTrackingSession?
    
    private let handTrackingProvider = HandTrackingProvider()
    private var arkitSession: ARKitSession?
    
    private let poseDetector = HandPoseDetector()
    private var palmUpState: [HandSide: Bool] = [.left: false, .right: false]
    
    private var candidateStartTimes: [HandSide: Date] = [:]
    private var lastDebugLogTimes: [HandSide: Date] = [:]

    private var palmDetectionTask: Task<Void, Never>?

    
    // MARK: - Start
    // 핸드 트래킹 시작
    func start() async {
        #if targetEnvironment(simulator)
        print("Simulator에서는 hand tracking을 시작하지 않습니다.")
        return
        #else
        // 공간 추적 세션 생성
        let session = SpatialTrackingSession()

        // 손 추적
        let configuration = SpatialTrackingSession.Configuration(
            tracking: [.hand]
        )

        // 세션이 사라지지 않도록 저장하기
        _ = await session.run(configuration)
        trackingSession = session
        
        let arkitSession = ARKitSession()
        
        do {
            try await arkitSession.run([handTrackingProvider])
            self.arkitSession = arkitSession
            print("ARKit HandTrackingProvider 시작 성공")
        } catch {
            print("ARKit HandTrackingProvider 시작 실패:", error)
        }
        #endif
    }
    
    // MARK: - Palm Pose Detection
    func startPalmDetection(
        poseDebugMarkers: PoseDebugMarkers?,
        onEvent: @escaping (CharacterInteractionEvent) -> Void
    ) {
        #if targetEnvironment(simulator)
        print("Simulator에서는 palm pose detection을 시작하지 않습니다.")
        return
        #else
        palmDetectionTask?.cancel()

        palmDetectionTask = Task { @MainActor in
            for await update in handTrackingProvider.anchorUpdates {
                let anchor = update.anchor
                let side: HandSide = anchor.chirality == .left ? .left : .right

                guard anchor.isTracked else {
                    if palmUpState[side] == true {
                        palmUpState[side] = false
                        candidateStartTimes[side] = nil
                        onEvent(.openPalmUpEnded(hand: side))
                    }

                    continue
                }

                guard let debugInfo = poseDetector.evaluate(
                    hand: anchor,
                    side: side
                ) else {
                    if palmUpState[side] == true {
                        palmUpState[side] = false
                        candidateStartTimes[side] = nil
                        onEvent(.openPalmUpEnded(hand: side))
                    }

                    continue
                }

                updatePoseDebugMarkers(
                    poseDebugMarkers,
                    side: side,
                    debugInfo: debugInfo
                )

                printPoseDebugLogIfNeeded(
                    side: side,
                    debugInfo: debugInfo
                )

                updateOpenPalmUpState(
                    side: side,
                    debugInfo: debugInfo,
                    onEvent: onEvent
                )
            }
        }
        #endif
    }
    
    private func updateOpenPalmUpState(
        side: HandSide,
        debugInfo: HandPoseDebugInfo,
        onEvent: @escaping (CharacterInteractionEvent) -> Void
    ) {
        let isCurrentlyActive = palmUpState[side] ?? false
        let now = Date()

        if isCurrentlyActive {
            // 이미 손바닥 제스처가 활성화된 상태
            if debugInfo.isCandidateForExit {
                // 제스처가 유지된 상태에서 매 프레임마다 openPalmUpUpdated 호출
                onEvent(
                    .openPalmUpUpdated(
                        hand: side,
                        palmPosition: debugInfo.characterPalmTargetPosition
                    )
                )
            } else {
                palmUpState[side] = false
                candidateStartTimes[side] = nil

                print("🖐️ \(side.displayName) open palm up 해제")

                onEvent(.openPalmUpEnded(hand: side))
            }

            return
        }

        // 아직 인식 전이면 enter 기준을 만족해야 후보 상태로 봄
        guard debugInfo.isCandidateForEnter else {
            candidateStartTimes[side] = nil
            return
        }

        if candidateStartTimes[side] == nil {
            candidateStartTimes[side] = now
            print("⏳ \(side.displayName) open palm up 후보 시작")
            return
        }

        guard let startTime = candidateStartTimes[side] else {
            return
        }

        let holdDuration = now.timeIntervalSince(startTime)
        // HandPoseDetector에서 등록된 후보 포즈가 일정 이상 유지될 경우 확정
        if holdDuration >= SceneConfig.openPalmHoldDuration {
            palmUpState[side] = true
            candidateStartTimes[side] = nil

            print("✅ \(side.displayName) open palm up 확정")
            print("   palmPosition:", debugInfo.characterPalmTargetPosition)

            onEvent(
                .openPalmUpDetected(
                    hand: side,
                    palmPosition: debugInfo.characterPalmTargetPosition
                )
            )
        }
    }

    private func updatePoseDebugMarkers(
        _ poseDebugMarkers: PoseDebugMarkers?,
        side: HandSide,
        debugInfo: HandPoseDebugInfo
    ) {
        guard SceneConfig.shouldShowPoseDebugMarkers else {
            return
        }

        guard let markerSet = poseDebugMarkers?.markerSet(for: side) else {
            return
        }

        markerSet.palmCenter.setPosition(
            debugInfo.characterPalmTargetPosition,
            relativeTo: nil
        )

        markerSet.palmNormalEnd.setPosition(
            debugInfo.characterPalmTargetPosition,
            relativeTo: nil
        )

        let isCandidate = debugInfo.isCandidateForEnter

        markerSet.palmCenter.setColor(
            isCandidate ? .yellow : .systemPurple
        )

        markerSet.palmNormalEnd.setColor(
            debugInfo.isPalmFacingUpEnter ? .yellow : .orange
        )
    }

    private func printPoseDebugLogIfNeeded(
        side: HandSide,
        debugInfo: HandPoseDebugInfo
    ) {
        guard SceneConfig.shouldPrintPoseDebugLog else {
            return
        }

        let now = Date()

        if let lastTime = lastDebugLogTimes[side],
           now.timeIntervalSince(lastTime) < SceneConfig.poseDebugLogInterval {
            return
        }

        lastDebugLogTimes[side] = now

        let holdText: String

        if let startTime = candidateStartTimes[side] {
            let hold = now.timeIntervalSince(startTime)
            holdText = String(format: "%.2f", hold)
        } else {
            holdText = "-"
        }

        print("""
        [POSE] \(side.displayName)
          palmDot: \(format(debugInfo.palmUpDot)) / enter \(SceneConfig.palmUpDotEnterThreshold)
          spread: \(format(debugInfo.fingerSpreadScore)) / enter \(SceneConfig.fingerSpreadEnterThreshold)
          straightness: \(format(debugInfo.fingerStraightnessScore)) / enter \(SceneConfig.fingerStraightnessEnterThreshold)
          thumb-index: \(format(debugInfo.thumbIndexSpreadScore)) / enter \(SceneConfig.thumbIndexSpreadEnterThreshold)
          candidate: \(debugInfo.isCandidateForEnter)
          active: \(palmUpState[side] ?? false)
          hold: \(holdText)
          palmPosition: \(debugInfo.characterPalmTargetPosition)
        """)
    }

    private func format(_ value: Float) -> String {
        String(format: "%.2f", value)
    }
    
    // MARK: - Hand Markers
    // 오른손/왼손 마커를 생성 후 반환
    func makeHandMarkers() -> HandMarkers {
        let left = makeHandMarker(for: .left)
        let right = makeHandMarker(for: .right)

        return HandMarkers(
            left: left,
            right: right
        )
    }
    
    // 전달 받은 손에 맞추어 마커 생성
    private func makeHandMarker(for side: HandSide) -> HandMarker {
        let marker = DebugMarkerFactory.makeFingerTipMarker(
            name: side.markerName,
            color: side.defaultColor
        )

        marker.isEnabled = SceneConfig.shouldShowFingerTipMarkers

        let anchor = side.makeIndexFingerAnchor()

        // 현재는 거리 기반 감지를 사용하지만, 손 anchor가 별도 physics simulation에 묶이지 않도록 유지
        anchor.anchoring.physicsSimulation = .none

        anchor.addChild(marker)

        let strokeAnchors = side.makeStrokeAnchors()

        for strokeAnchor in strokeAnchors {
            strokeAnchor.anchoring.physicsSimulation = .none
        }

        return HandMarker(
            side: side,
            anchor: anchor,
            marker: marker,
            strokeAnchors: strokeAnchors
        )
    }
}
