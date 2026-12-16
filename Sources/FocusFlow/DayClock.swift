import AppKit
import Observation

/// The current time for views. SwiftUI does not notice time passing, so a window left open overnight
/// kept showing yesterday. Views that read `DayClock.now` are redrawn every full hour, on a new day,
/// after sleep and when the clock or time zone changes.
@MainActor @Observable
final class DayClock {
    static let shared = DayClock()

    static var now: Date { shared.now }

    var now: Date {
        _ = ticks
        return Date()
    }

    private var ticks = 0
    @ObservationIgnored private var timer: Timer?

    init() {
        let center = NotificationCenter.default
        for name in [Notification.Name.NSCalendarDayChanged, .NSSystemClockDidChange, .NSSystemTimeZoneDidChange] {
            observe(name, in: center)
        }
        observe(NSWorkspace.didWakeNotification, in: NSWorkspace.shared.notificationCenter)
        scheduleNextHour()
    }

    func refresh() {
        ticks += 1
        scheduleNextHour()
    }

    private func observe(_ name: Notification.Name, in center: NotificationCenter) {
        center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
    }

    private func scheduleNextHour() {
        timer?.invalidate()
        guard let next = Calendar.current.nextDate(after: Date(), matching: DateComponents(minute: 0, second: 0),
                                                   matchingPolicy: .nextTime) else { return }
        let timer = Timer(fire: next, interval: 0, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        timer.tolerance = 5
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }
}
