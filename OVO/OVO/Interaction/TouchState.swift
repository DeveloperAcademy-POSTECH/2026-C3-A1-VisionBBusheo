// 접촉 상태 저장용 class

import Foundation

final class TouchState {
    var isLeftTouching = false
    var isRightTouching = false
    var hasPrintedBoundsInfo = false
    var isLeftInPettingRange = false
    var isRightInPettingRange = false
    var leftTouchCandidateStartedAt: Date?
    var rightTouchCandidateStartedAt: Date?
    let leftPettingState = PettingGestureState()
    let rightPettingState = PettingGestureState()
}
