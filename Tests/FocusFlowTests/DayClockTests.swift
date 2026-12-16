import Foundation
import Observation
import Testing
@testable import FocusFlow

@Suite("Views follow the clock")
@MainActor
struct DayClockTests {
    init() { TestSupport.isolate() }

    private final class Flag: @unchecked Sendable { var value = false }

    private func redraws(reading read: () -> Void, after change: () -> Void) -> Bool {
        let flag = Flag()
        withObservationTracking(read) { flag.value = true }
        change()
        return flag.value
    }

    @Test func aNewDayRedrawsViewsThatShowTheDate() {
        #expect(redraws(reading: { _ = DayClock.now }) {
            NotificationCenter.default.post(name: .NSCalendarDayChanged, object: nil)
        })
    }

    @Test func todaysFocusTimeFollowsTheClockToo() {
        let stats = StatsStore()
        #expect(redraws(reading: { _ = stats.todayFocusMinutes }) { DayClock.shared.refresh() })
    }

    @Test func returnsTheRealTime() {
        #expect(abs(DayClock.now.timeIntervalSinceNow) < 1)
    }
}
