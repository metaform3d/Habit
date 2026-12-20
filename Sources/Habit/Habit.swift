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

struct State: Codable {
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

    mutating func cycle(_ index: Int) {
        let val = self[index]
        self[index] = (val + 1) % (Palette.maxIndex + 1)
    }
}

@MainActor @Observable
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

    static var persist: Persistent<State>?

    let monthLayout: MonthLayout

    init(context: AppContext) {
        let now = LocalDate.today()
        let days = Gregorian.daysInMonths(year: now.year)
        let jan1 = Gregorian.weekdayOfJanuary1(year: now.year)

        Habit.persist = .init("\(now.year)", default: .init())
        self.monthLayout = .init(now.year)

        func array(compact: Bool) -> Node {
            var gridChildren: [Node] = []
            var doy = 1
            for (index, (name, days)) in zip(MonthLayout.names, days).enumerated() {
                gridChildren.append(Label(name))
                if compact {
                    gridChildren.append(BarcodeButton(firstDay: doy, days: days) {
                        openMonth(index)
                    })
                    doy += days
                } else {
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
            context.showModalLayer("month", [.fade])
        }

        let ui = UILayer(context: context, theme: .dark) {
            VStack(spacing: 8) {
                HStack {
                    Label("\(now.year)").font(size: 22)
                    Spacer()
                    Label("Information")
                    Spacer()
                    Button("Config") {}
                    Button("Reset") {
                        Habit.persist?.value.reset()
                    }
                }
                SizeSelector {
                    array(compact: false)
                    array(compact: true)
                }
            }.padding(20)
        }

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

        context.addLayer(ui)
    }
}
