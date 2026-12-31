import Foundation

/// Something the user wants a pet to say from time to time.
public struct Reminder: Codable, Equatable, Identifiable {
    /// In minutes.
    public static let intervalRange = 5...480
    /// The longest text that fits on the speech bubble's two lines.
    public static let textLength = 40
    /// The most reminders the user can have.
    public static let limit = 10

    public private(set) var id = UUID()
    /// As the user typed it. Show `cleanText` instead.
    public var text = ""
    public var minutes = 60
    public var isOn = true

    public init() {}

    /// Reads each value separately, so that a missing or invalid one doesn't lose the rest.
    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? values.decode(UUID.self, forKey: .id)) ?? id
        text = (try? values.decode(String.self, forKey: .text)) ?? text
        let saved = (try? values.decode(Int.self, forKey: .minutes)) ?? minutes
        minutes = min(max(saved, Self.intervalRange.lowerBound), Self.intervalRange.upperBound)
        isOn = (try? values.decode(Bool.self, forKey: .isOn)) ?? isOn
    }

    /// The text on one line, cut to fit. Done here rather than on saving, so as not to change the text while it is typed.
    public var cleanText: String {
        let line = text.split(whereSeparator: \.isNewline).joined(separator: " ").trimmingCharacters(in: .whitespaces)
        return String(line.prefix(Self.textLength)).trimmingCharacters(in: .whitespaces)
    }
}

/// Decides when each reminder appears. Stores when they are due rather than counting down, so it stays right
/// while the Mac sleeps.
public struct ReminderSchedule {
    /// How long without input means that the user is away, in seconds.
    public static let awayAfter = 5 * 60.0
    /// Seconds between two reminders, so that the user can read each one.
    private static let gap = 20.0

    private struct Due {
        let date: Date
        /// The interval that gave this date.
        let minutes: Int
    }

    private var due: [UUID: Due] = [:]
    private var lastShown = Date.distantPast

    public init() {}

    /// Returns the reminder to show now, if any. One that is due waits until `canShow`, and then appears once,
    /// however long it waited. Its next interval starts when it appears.
    public mutating func update(now: Date, reminders: [Reminder], canShow: Bool) -> Reminder? {
        let active = reminders.filter { $0.isOn && !$0.cleanText.isEmpty }
        let old = due
        due = [:]   // forgets reminders that were deleted or switched off
        for reminder in active {
            let next = Self.next(for: reminder, from: now)
            // A date more than one interval away means that the clock was changed.
            if let current = old[reminder.id], current.minutes == reminder.minutes, current.date <= next.date {
                due[reminder.id] = current
            } else {
                due[reminder.id] = next
            }
        }

        // A last reminder in the future also means that the clock was changed.
        let isTooSoon = (0..<Self.gap).contains(now.timeIntervalSince(lastShown))
        guard canShow, !isTooSoon,
              let first = active.min(by: { due[$0.id]!.date < due[$1.id]!.date }), due[first.id]!.date <= now else { return nil }
        due[first.id] = Self.next(for: first, from: now)
        lastShown = now
        return first
    }

    private static func next(for reminder: Reminder, from now: Date) -> Due {
        Due(date: now.addingTimeInterval(Double(reminder.minutes) * 60), minutes: reminder.minutes)
    }
}
