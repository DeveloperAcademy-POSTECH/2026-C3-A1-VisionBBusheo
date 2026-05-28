import SwiftUI

/// Maintains app-wide state
@MainActor
@Observable
class AppModel {
    let immersiveSpaceID = "ImmersiveSpace"  // show, hide immersive 할떄 필요한 id?
    let fullSpaceID = "FullSpace" // 공간 전환 시 필요한 id
    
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
}
