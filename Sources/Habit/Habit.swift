import Jynx
import LCommon
import Observation

enum Palette {
    static let orange = Color(hex: 0xF0B018)
    static let green = Color(hex: 0x18F079)
    static let blue = Color(hex: 0x1888F0)
    static let unset = Color(hex: 0x534B58)
    static let disabled = Color(hex: 0x575757)

    static let maxIndex = 3
    static func color(index: Int) -> Color {
        switch index {
        case 1: Palette.green 
        case 2: Palette.orange
        case 3: Palette.blue
        default: Palette.unset
        }
    }
}

@MainActor
struct CalendarState: Codable {
    private var values: [Int] = []

    subscript(index: Int) -> Int {
        get { 
            guard index < values.count else { return 0 }
            return values[index]
        }
        set {
            while values.count <= index {
                values.append(0)
            }
            values[index] = newValue
        }
    }

    mutating func reset() {
        values = []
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
    var doyToday: Int = 1

    init(_ year: Int) {
        self.calendar = .init("\(year)", default: .init())
        self.goals = .init("goals", default: .init())
        updateStats()
    }

    subscript(index: Int) -> Int {
        get { calendar[index] }
        set { 
            calendar[index] = newValue 
            updateStats()
        }
    }

    func updateStats() {
        counts = [0, 0, 0]
        runs = [0, 0, 0]
        var runIndex = -1
        var runLength = 0
        total = 0
        for i in (0 ... doyToday) {
            let idx = calendar[i] - 1
            if total != 0 {
                total += 1
            }
            guard idx >= 0 else {
                runIndex = -1
                continue 
            }
            if total == 0 {
                total = 1
            }
            counts[idx] += 1
            if idx == runIndex {
                runLength += 1
            } else {
                runIndex = idx
                runLength = 1
            }
            if runIndex == idx && runs[idx] < runLength {
                runs[idx] = runLength
            }
        }
    }

    func stats(_ index: Int) -> String {
        guard total > 0 else { return "- (-)" }
        let frac = Float(counts[index]) / Float(total)
        return "\(frac.percent(decimals: 0)) (\(runs[index]))"
    }

    func cycle(_ index: Int) {
        let val = self[index]
        self[index] = (val + 1) % (goals.goalCount + 1)
    }

    func isFuture(_ doy: Int) -> Bool {
        doy > doyToday
    }

    func reset() {
        calendar.reset()
        updateStats()
    }
}

@MainActor
final class MonthLayout {
    let year: Int
    var month: Int = 0
    var weekday: Int = 1
    var numDays: Int = 31
    var doy0: Int = 1

    static let names = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]

    init(_ year: Int) {
        self.year = year
    }

    var label: String { MonthLayout.names[month] }

    func ui() -> Node {
        var days: [Node] = []
        let start = 1 - weekday
        for day in (start ..< 50) {
            if day >= 1 && day <= numDays {
                days.append(DOYButton(face: day, index: doy0 + day - 1))
            } else {
                days.append(Spacer())
            }
            if (days.count % 7) == 0 && day >= numDays {
                break
            }
        }
        return Grid(equalColumns: 7, { days })
    }
}

@main
final class Habit: App {
    static let config = AppConfig(
        title: "Habit", 
        width: 800, 
        height: 600, 
        frames: .onDemand
    )

    static var model: Model?

    let monthLayout: MonthLayout
    let goalsDialog: GoalsDialog

    init(context: AppContext) {
        let now = LocalDate.today()
        let days = Gregorian.daysInMonths(year: now.year)
        let jan1 = Gregorian.weekdayOfJanuary1(year: now.year)

        let model = Model(now.year)
        Habit.model = model
        self.monthLayout = .init(now.year)
        self.goalsDialog = .init(context: context)

        model.doyToday = now.day
        for i in 1 ..< now.month {
            model.doyToday += days[i]
        }
        model.updateStats()

        func array(compact: Bool) -> Node {
            var gridChildren: [Node] = []
            var doy = 1
            for (index, days) in days.enumerated() {
                let name = MonthLayout.names[index]
                if compact {
                    gridChildren.append(Label(name))
                    gridChildren.append(FullMonthButton(firstDay: doy, days: days) {
                        openMonth(index)
                    })
                    doy += days
                } else {
                    gridChildren.append(Button(name) {
                        openMonth(index)
                    })
                    var buttons: [Node] = []
                    for i in 1 ... days {
                        buttons.append(DOYButton(face: i, index: doy))
                        doy += 1
                    }
                    gridChildren.append(HStack(spacing: 2, children: buttons))
                }
            }
            return Grid(columns: [.auto, compact ? .flex() : .auto], { gridChildren })
        }

        func info() -> Node {
            var elts: [Node] = []
            for i in 0 ..< 3 {
                func hide() -> Bool {
                    i >= model.goals.goalCount
                }
                if i != 0 {
                    elts.append(
                        Rectangle().fill(\.border).frame(width: 3, height: 22)
                            .hidden(when: hide)
                    )
                }
                let color = Palette.color(index: i + 1)
                elts.append(
                    Circle().fill(color).frame(width: 12, height: 12)
                        .hidden(when: hide)
                )
                elts.append(
                    Label { model.goals[i].name }.foreground(color)
                        .hidden(when: hide)
                )
                elts.append(
                    Label { model.stats(i) }
                        .hidden(when: hide)
                )
            }
            return HStack(children: elts).padding(15).border(\.border).cornerRadius(10)
        }

        func buttons() -> Node {
            HStack {
                Button("Config") {
                    self.goalsDialog.show(model: model) 
                }
                Button("Reset") {
                    context.showModalLayer("reset", [.fade, .blur]) { result in
                        if result == .ok {
                            model.reset()
                        }
                    }
                }
            }
        }

        let ui = UILayer(context: context, theme: .dark) {
            VStack(spacing: 8, alignment: .center) {
                SizeSelector {
                    HStack {
                        Label("\(now.year)").font(size: 22)
                        Spacer()
                        info()
                        Spacer()
                        buttons()
                    }
                    VStack {
                        HStack {
                            Label("\(now.year)").font(size: 22)
                            Spacer()
                            buttons()
                        }
                        info().align(.center)
                    }
                }
                SizeSelector {
                    array(compact: false)
                    array(compact: true)
                }
            }.padding(20)
        }
        ui.autoScale = 0.8
        context.addLayer(ui)

        context.addModalLayer("month") { [monthLayout] in 
            UILayer(context: context, theme: .dark, opaque: false) {
                VStack(alignment: .center, justify: .center) {
                    VStack(spacing: 14) {
                        HStack {
                            Label("\(now.year)")
                            Spacer()
                            Label(monthLayout.label)
                            Spacer()
                            DismissButton(.cancel)
                        }
                        monthLayout.ui()
                    }
                    .padding(20).frame(width: 300).background(\.surface, cornerRadius: 12).border(\.border)
                }.padding(16)
            } 
        }
        func openMonth(_ month: Int) {
            var dayOfWeek = jan1
            var dayOfYear = 1
            for i in 0 ..< month {
                dayOfWeek = (dayOfWeek + days[i]) % 7
                dayOfYear += days[i]
            }
            monthLayout.month = month
            monthLayout.numDays = days[month]
            monthLayout.weekday = dayOfWeek
            monthLayout.doy0 = dayOfYear
            context.showModalLayer("month", [.fade, .blur])
        }

        let confirm = UILayer(context: context, theme: .dark, opaque: false) {
            VStack(alignment: .center, justify: .center) {
                VStack(spacing: 14) {
                    Label("Clear all marked days?").font(size: 18)
                    Label("Change cannot be undone.").wrap().foreground(\.mutedText)
                    HStack { Spacer(); DismissButtons() }
                }
                .padding(20).frame(width: 300).background(\.surface, cornerRadius: 12).border(\.border)
            }.padding(16)
        }
        context.addModalLayer("reset", confirm)
    }
}
