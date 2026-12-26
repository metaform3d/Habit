import Jynx
import JynxUI2

/// A year in which to mark each day with the goal that was reached. A wide window shows a button
/// for every day; a narrow one shows a bar for every month, which opens as a calendar page.
@main
struct Habit: App {
    static let config = AppConfig(
        title: "Habit",
        width: 800,
        height: 600,
        frames: .onDemand
    )

    let context: AppContext
    let layout: Layout<Model>

    init(context: AppContext) {
        self.context = context
        let model = Model(today: .today())
        let draft = GoalsDraft()
        let style = StyleSheet.app(.dark)

        // Each month's dialog has a different structure, so it is made when shown.
        func open(_ month: Int) {
            context.addModalLayer("month") { Layout(model, style: style, .month(month, of: model).dialog(width: 300)) }
            context.showModalLayer("month", [.fade, .blur])
        }
        context.addModalLayer("goals", Layout(draft, style: style, .goals().dialog(width: 520)))
        context.addModalLayer("reset", Layout(model, style: style, .vStack(.sections, [
            .text("Clear all marked days?", .heading),
            .text("Change cannot be undone.", .info),
            .hStack(.answers, [.dismiss(.cancel), .dismiss(.ok)]).hAlign(.end),
        ]).dialog(width: 300)))

        let title: UIElement<Model> = .text(\.title, .title)
        let buttons: UIElement<Model> = .hStack([
            .button("Config") { model in
                draft.load(from: model)
                context.showModalLayer("goals", [.fade, .blur]) { if $0 == .ok { draft.save(to: model) } }
            },
            .button("Reset", .danger) { model in
                context.showModalLayer("reset", [.fade, .blur]) { if $0 == .ok { model.reset() } }
            },
        ]).keepWidth()

        layout = Layout(model, style: style, .vStack(.page, [
            .firstFitting([
                .hStack([title, .hSpacer(), .summary(), .hSpacer(), buttons]),
                .vStack([.hStack([title, .hSpacer(), buttons]), .summary().hAlign(.center)]),
            ]),
            .firstFitting([
                .days(of: model, open: open).hAlign(.center),
                .bars(of: model, open: open),
            ]),
        ]))
        layout.show(in: context)
    }

    func update(_ time: FrameTime) {
        layout.arrange(filling: context, shrinkingTo: 0.8)
    }

    func draw(_ frame: GPUFrame) {
        frame.renderPass(clear: Theme.dark.background) { _ in }
    }
}

extension UIElement {
    /// A panel in the middle of the window.
    func dialog(width: Double) -> UIElement {
        tag(.dialog).frame(width: width).centered().tag(.margin)
    }
}

extension UIElement<Model> {
    /// How each goal is going.
    static func summary() -> UIElement {
        var parts: [UIElement] = []
        for goal in 0 ..< Palette.maxIndex {
            if goal > 0 { parts.append(.empty.tag(.separator).show(\.[hasGoal: goal])) }
            parts.append(.hStack([
                .empty.tag(.goal(goal), .dot), .text(\.[goalName: goal], .goal(goal)), .text(\.[stats: goal]),
            ]).show(\.[hasGoal: goal]))
        }
        return .hStack(parts).keepWidth().tag(.summary)
    }

    /// A button for every day, a month to a row.
    static func days(of model: Model, open: @escaping @MainActor (Int) -> Void) -> UIElement {
        var cells: [UIElement] = []
        for (month, length) in model.monthLengths.enumerated() {
            cells.append(.button(Model.monthNames[month]) { _ in open(month) })
            cells.append(.hStack(.days, (1 ... length).map { .day($0, of: month, in: model) }))
        }
        return .grid(columns: 2, alignment: .stretch, cells).tag(.year)
    }

    /// A bar for every month.
    static func bars(of model: Model, open: @escaping @MainActor (Int) -> Void) -> UIElement {
        var cells: [UIElement] = []
        for month in model.monthLengths.indices {
            let face = MonthFace(days: model.firstDay(ofMonth: month) ..< model.firstDay(ofMonth: month + 1))
            cells.append(.text(Model.monthNames[month]))
            cells.append(.button(face) { _ in open(month) }.tag(.bar))
        }
        return .grid(columns: 2, cells).tag(.year)
    }

    /// One month as a calendar page.
    static func month(_ month: Int, of model: Model) -> UIElement {
        let before: [UIElement] = Array(repeating: .empty, count: model.firstWeekday(ofMonth: month))
        return .vStack(.sections, [
            .hStack([.text(\.title), .hSpacer(), .text(Model.monthNames[month]), .hSpacer(), .dismiss(.cancel)]),
            .grid(equalColumns: 7, before + (1 ... model.monthLengths[month]).map { .day($0, of: month, in: model, .inMonth) }).tag(.month),
        ])
    }

    /// Marks a day with the next goal when pressed.
    static func day(_ number: Int, of month: Int, in model: Model, _ tags: StyleTag...) -> UIElement {
        let doy = model.firstDay(ofMonth: month) + number - 1
        let button: UIElement = .button(DayFace(doy: doy, number: number)) { $0.cycle(doy) }.tag(.day)
        return tags.reduce(button) { $0.tag($1) }.enable(\.[hasCome: doy])
    }
}
