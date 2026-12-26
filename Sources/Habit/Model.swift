import Jynx
import LCommon
import Observation

/// One day's mark. Each day is an object of its own, so changing one redraws only what shows it.
@MainActor @Observable
final class Day {
    /// 0 for none, or a goal from 1.
    var mark = 0
}

/// The marks of a year's days. Saved as a list of marks by day of the year, where the first is unused.
@MainActor
final class CalendarState: Codable {
    /// 1 January is first. There are always enough for a leap year.
    private let days = (1 ... 366).map { _ in Day() }

    init() {}

    /// The mark of a day, counted from 1.
    subscript(doy: Int) -> Int {
        get { days[doy - 1].mark }
        set {
            assert((0 ... Palette.maxIndex).contains(newValue), "there is no goal \(newValue)")
            days[doy - 1].mark = newValue
        }
    }

    func reset() {
        for day in days where day.mark != 0 { day.mark = 0 }
    }

    private enum CodingKeys: CodingKey { case values }

    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self).decode([Int].self, forKey: .values)
        assert(values.count <= days.count + 1, "more days saved than there are in a year")
        for (day, mark) in zip(days, values.dropFirst()) { day.mark = mark }
    }

    /// Reads every day, which is how `Persistent` notices when one changes.
    func encode(to encoder: any Encoder) throws {
        var values = [0] + days.map(\.mark)
        while values.last == 0 { values.removeLast() }
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(values, forKey: .values)
    }
}

@MainActor
struct GoalState: Codable {
    struct Goal: Codable {
        var name: String
        var description: String
    }

    var goalCount = 3
    var goal1 = Goal(name: "Green", description: "The green goal")
    var goal2 = Goal(name: "Orange", description: "The orange goal")
    var goal3 = Goal(name: "Blue", description: "The blue goal")

    subscript(index: Int) -> Goal {
        get { 
            switch index {
            case 0: return goal1
            case 1: return goal2
            case 2: return goal3
            default:
                clientAPIUsageError("goal index out of range")
                return goal1
            }
        }
        set {
            switch index {
            case 0: goal1 = newValue
            case 1: goal2 = newValue
            case 2: goal3 = newValue
            default:
                clientAPIUsageError("goal index out of range")
            }
        }
    }
}

@MainActor @Observable
final class Model {
    private let calendar: Persistent<CalendarState>
    let goals: Persistent<GoalState>
    var counts: [3 of Int] = [0, 0, 0]
    var runs: [3 of Int] = [0, 0, 0]
    var total = 0
    let year: Int
    /// Days in each month, January first.
    let monthLengths: [Int]
    /// Today's day of the year, from 1.
    private(set) var doyToday = 1

    init(today: LocalDate) {
        year = today.year
        self.monthLengths = Gregorian.daysInMonths(year: year)
        self.calendar = .init("\(year)", default: .init())
        self.goals = .init("goals", default: .init())
        doyToday = firstDay(ofMonth: today.month - 1) + today.day - 1
        assert(firstDay(ofMonth: 12) == Gregorian.daysInYear(year) + 1)
        assert((firstDay(ofMonth: today.month - 1) ..< firstDay(ofMonth: today.month)).contains(doyToday))
        updateStats()
    }

    /// The day of the year that a month starts on. January is month 0.
    func firstDay(ofMonth month: Int) -> Int { monthLengths[..<month].reduce(1, +) }

    subscript(index: Int) -> Int {
        get { calendar[index] }
        set { 
            calendar[index] = newValue 
            updateStats()
        }
    }

    func updateStats() {
        var counts: [3 of Int] = [0, 0, 0]
        var runs: [3 of Int] = [0, 0, 0]
        var runIndex = -1
        var runLength = 0
        var total = 0  // days since the first marked one
        for doy in 1 ... doyToday {
            let idx = calendar[doy] - 1
            if total != 0 || idx >= 0 { total += 1 }
            guard idx >= 0 else {
                runIndex = -1
                continue
            }
            counts[idx] += 1
            runLength = idx == runIndex ? runLength + 1 : 1
            runIndex = idx
            runs[idx] = max(runs[idx], runLength)
        }
        assert(counts[0] + counts[1] + counts[2] <= total && total <= doyToday)
        self.counts = counts
        self.runs = runs
        self.total = total
    }

    func cycle(_ index: Int) {
        let val = self[index]
        self[index] = (val + 1) % (goals.goalCount + 1)
    }

    func reset() {
        calendar.reset()
        updateStats()
    }
}

/// What the UI shows. Goals and months are counted from 0 here, and days of the year from 1.
extension Model {
    static let monthNames = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]

    var title: String { "\(year)" }

    /// Whether a day has come, so it can be marked.
    subscript(hasCome doy: Int) -> Bool { doy <= doyToday }

    subscript(hasGoal goal: Int) -> Bool { goal < goals.goalCount }
    subscript(goalName goal: Int) -> String { goals[goal].name }
    /// How often a goal was reached, and the most days in a row.
    subscript(stats goal: Int) -> String {
        guard total > 0 else { return "- (-)" }
        let frac = Float(counts[goal]) / Float(total)
        return "\(frac.percent(decimals: 0)) (\(runs[goal]))"
    }

    /// The day of the week that a month starts on, 0 for Sunday.
    func firstWeekday(ofMonth month: Int) -> Int {
        (Gregorian.weekdayOfJanuary1(year: year) + firstDay(ofMonth: month) - 1) % 7
    }
}
