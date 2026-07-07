import Foundation

/// 테스트용 수동 시계. Date() 대신 주입하여 시간 조건을 결정적으로 만든다.
final class ManualClock {
    private(set) var current: Date

    init(start: Date = Date(timeIntervalSinceReferenceDate: 0)) {
        current = start
    }

    func advance(by interval: TimeInterval) {
        current = current.addingTimeInterval(interval)
    }

    var now: () -> Date {
        { self.current }
    }
}
