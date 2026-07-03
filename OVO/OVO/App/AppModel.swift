import SwiftUI
import ARKit

/// Maintains app-wide state
@MainActor
@Observable
class AppModel {
    let splashWindowID = "splash"
    let mainWindowID = "main"
    let immersiveSpaceID = "ImmersiveSpace"  // show, hide immersive 할떄 필요한 id?
    
    enum ImmersionLevel {
        case mixed, progressive, full
    }
    var immersionLevel: ImmersionLevel = .mixed
    
    var immersionStyle: ImmersionStyle {
        switch immersionLevel {
        case .mixed:       return .mixed
        case .progressive: return .progressive(0.0...1.0, initialAmount: 0.5)
        case .full:        return .full
        }
    }
    
    /// Fully immersive space가 열렸는지 닫혔는지 구분
    var isShowingFull: Bool {
        get { immersionLevel == .full }
        set { immersionLevel = newValue ? .full : .mixed }
    }
    
    /// opacity 조절을 위한 상태 flag
    var isTransitioningImmersion: Bool = false
    
    var islandPosition: SIMD3<Float> = SceneConfig.islandPosition

    func updateIslandPosition(_ position: SIMD3<Float>) {
        islandPosition = position
    }

    
    // MARK: - Feature Flags
    /// 주변 공간 인식 기능을 사용하게 될 경우  true로 전환 필요.
    /// false이면 권한 안내 화면에서 주변 공간 인식 항목을 숨기고, 권한을 요청하지 않음.
    var shouldUseWorldSensingPermission = false

    /// 나중에 주변 공간 인식이 앱 실행에 필수적이 되면 true로 바꿀 것.
    var isWorldSensingPermissionRequired = false

    // MARK: - App Flow
    // 앱의 현재 화면을 결정하는 enum
    enum AppPhase {
        case splash
        case permissionOnboarding
        case tutorial
        case readyToEnterImmersive
        case immersive
    }
    
    
    // 초기 화면 -> splash
    var appPhase: AppPhase = .splash

    // 화면 전환용 함수
    func finishSplash() {
        routeAfterSplash()
    }

    func routeAfterSplash() {
        if !hasSeenPermissionOnboarding {
            appPhase = .permissionOnboarding
        } else if SceneConfig.shouldReplayTutorial || !hasCompletedTutorial {
            appPhase = .tutorial
        } else {
            appPhase = .readyToEnterImmersive
        }
    }

    func finishPermissionOnboarding() {
        hasSeenPermissionOnboarding = true

        if SceneConfig.shouldReplayTutorial || !hasCompletedTutorial {
            appPhase = .tutorial
        } else {
            appPhase = .readyToEnterImmersive
        }
    }

    func finishTutorial() {
        hasCompletedTutorial = true
        appPhase = .readyToEnterImmersive
    }

    func enterImmersiveExperience() {
        appPhase = .immersive
    }

    func leaveImmersiveExperience() {
        appPhase = .readyToEnterImmersive
        islandPosition = SceneConfig.islandPosition   // 섬 위치 초기화
    }
    
    var hasSeenPermissionOnboarding: Bool {
        didSet {
            UserDefaults.standard.set(
                hasSeenPermissionOnboarding,
                forKey: AppStorageKey.hasSeenPermissionOnboarding
            )
        }
    }

    var hasRequestedHandTrackingPermission: Bool {
        didSet {
            UserDefaults.standard.set(
                hasRequestedHandTrackingPermission,
                forKey: AppStorageKey.hasRequestedHandTrackingPermission
            )
        }
    }

    var hasRequestedWorldSensingPermission: Bool {
        didSet {
            UserDefaults.standard.set(
                hasRequestedWorldSensingPermission,
                forKey: AppStorageKey.hasRequestedWorldSensingPermission
            )
        }
    }

    var hasCompletedTutorial: Bool {
        didSet {
            UserDefaults.standard.set(
                hasCompletedTutorial,
                forKey: AppStorageKey.hasCompletedTutorial
            )
        }
    }
    
    // 시연용 리셋 함수
    func resetIntroFlowForDemo() {
        guard SceneConfig.shouldReplayIntroFlow else { return }

        appPhase = .splash

        selectedMode = nil
        shouldShowPermissionNotice = false
        isShowingFull = false
    }

    init() {
        let defaults = UserDefaults.standard
        
        self.hasSeenPermissionOnboarding = UserDefaults.standard.bool(
            forKey: AppStorageKey.hasSeenPermissionOnboarding
        )

        self.hasRequestedHandTrackingPermission = UserDefaults.standard.bool(
            forKey: AppStorageKey.hasRequestedHandTrackingPermission
        )

        self.hasRequestedWorldSensingPermission = UserDefaults.standard.bool(
            forKey: AppStorageKey.hasRequestedWorldSensingPermission
        )

        self.hasCompletedTutorial = UserDefaults.standard.bool(
            forKey: AppStorageKey.hasCompletedTutorial
        )
        
        backgroundVolume = defaults.object(forKey: "backgroundVolume") as? Double ?? 50
        positionalVolume = defaults.object(forKey: "positionalVolume") as? Double ?? 50
    }
    
    // MARK: - Immersive Space State
    enum ImmersiveSpaceState {
        case closed
        case inTransition
        case open
    }
    
    // toggle에서 현재 선택된 버튼이 뭔지?
    var selectedMode: ControlMode? = nil
    
    // Toggle Buttom 상태
    enum ControlMode {
        case full
        case info
        case setting
    }
    
    var immersiveSpaceState = ImmersiveSpaceState.closed

    // MARK: - Audio Settings
    var soundEffectVolume: Double = 80
    
    var backgroundVolume: Double {
            didSet { UserDefaults.standard.set(backgroundVolume, forKey: "backgroundVolume") }
    }
    var positionalVolume: Double {
            didSet { UserDefaults.standard.set(positionalVolume, forKey: "positionalVolume") }
    }
    
    
    // MARK: - Permission State
    // 권한 요청 상태 분기 처리
    enum PermissionState: Equatable {
        case notDetermined              // 권한 요청 전
        case requesting                 // 권한 요청 중
        case allowed                    // 허용됨
        case denied                     // 거부됨
        case unavailableOnSimulator     // 시뮬레이터 상태여서 실제 손 추적 불가
        case failed(String)             // 오류

        var isAllowedForAppFlow: Bool {
            switch self {
            case .allowed, .unavailableOnSimulator:
                return true
            default:
                return false
            }
        }
        
        var isDeniedLike: Bool {
            switch self {
            case .denied, .failed:
                return true
            default:
                return false
            }
        }

        var displayText: String {
            switch self {
            case .notDetermined:
                return "아직 요청하지 않음"
            case .requesting:
                return "요청 중"
            case .allowed:
                return "허용됨"
            case .denied:
                return "거부됨"
            case .unavailableOnSimulator:
                return "시뮬레이터에서는 사용할 수 없음"
            case .failed(let message):
                return "오류: \(message)"
            }
        }

        init(_ status: ARKitSession.AuthorizationStatus?) {
            guard let status else {
                self = .notDetermined
                return
            }

            switch status {
            case .allowed:
                self = .allowed
            case .denied:
                self = .denied
            case .notDetermined:
                self = .notDetermined
            @unknown default:
                self = .failed("알 수 없는 권한 상태")
            }
        }
    }

    var handTrackingPermissionState: PermissionState = .notDetermined
    var worldSensingPermissionState: PermissionState = .notDetermined

    var canUseHandInteraction: Bool {
        handTrackingPermissionState == .allowed
    }

    var shouldShowInteractionPermissionWarning: Bool {
        !canUseHandInteraction
    }
    
    var canContinueAfterPermissionRequest: Bool {
        if isWorldSensingPermissionRequired {
            return handTrackingPermissionState.isAllowedForAppFlow &&
            worldSensingPermissionState.isAllowedForAppFlow
        } else {
            // 손 추적 권한이 거부되어도 앱 진입 자체는 허용
            return true
        }
    }

    var hasDeniedRequiredPermission: Bool {
        if handTrackingPermissionState == .denied {
            return true
        }

        if isWorldSensingPermissionRequired && worldSensingPermissionState == .denied {
            return true
        }

        return false
    }

    private let permissionSession = ARKitSession()

    private var requiredAuthorizationTypes: [ARKitSession.AuthorizationType] {
        var types: [ARKitSession.AuthorizationType] = [.handTracking]

        if shouldUseWorldSensingPermission {
            types.append(.worldSensing)
        }

        return types
    }

    func refreshPermissionStatus() async {
        #if targetEnvironment(simulator)
        handTrackingPermissionState = .unavailableOnSimulator
        worldSensingPermissionState = shouldUseWorldSensingPermission ? .unavailableOnSimulator : .notDetermined
        #else
        let result = await permissionSession.queryAuthorization(for: requiredAuthorizationTypes)
        applyAuthorizationResult(result)
        #endif
    }

    @discardableResult
    func requestRequiredPermissions() async -> Bool {
        #if targetEnvironment(simulator)
        handTrackingPermissionState = .unavailableOnSimulator
        worldSensingPermissionState = shouldUseWorldSensingPermission ? .unavailableOnSimulator : .notDetermined
        return canContinueAfterPermissionRequest
        #else
        handTrackingPermissionState = .requesting

        if shouldUseWorldSensingPermission {
            worldSensingPermissionState = .requesting
        } else {
            worldSensingPermissionState = .notDetermined
        }

        let result = await permissionSession.requestAuthorization(for: requiredAuthorizationTypes)
        applyAuthorizationResult(result)
        
        hasRequestedHandTrackingPermission = true
        
        if shouldUseWorldSensingPermission {
            hasRequestedWorldSensingPermission = true
        }

        await refreshPermissionStatus()

        return canContinueAfterPermissionRequest
        #endif
    }

    private func applyAuthorizationResult(
        _ result: [ARKitSession.AuthorizationType: ARKitSession.AuthorizationStatus]
    ) {
        handTrackingPermissionState = PermissionState(result[.handTracking])

        if shouldUseWorldSensingPermission {
            worldSensingPermissionState = PermissionState(result[.worldSensing])
        } else {
            worldSensingPermissionState = .notDetermined
        }
    }
    
    var shouldShowPermissionNotice = false    
    
    // Immersive가 종료된 이후에 초기화
    func handleImmersiveClosed() {
        immersiveSpaceState = .closed
        appPhase = .readyToEnterImmersive
        isShowingFull = false
        selectedMode = nil
        shouldShowPermissionNotice = false
    }
    
    private enum AppStorageKey {
        static let hasSeenPermissionOnboarding = "hasSeenPermissionOnboarding"
        static let hasRequestedHandTrackingPermission = "hasRequestedHandTrackingPermission"
        static let hasRequestedWorldSensingPermission = "hasRequestedWorldSensingPermission"
        static let hasCompletedTutorial = "hasCompletedTutorial"
    }
}
