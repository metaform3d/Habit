import Jynx
import JynxUI2
import Observation

/// The goals being edited in the config dialog: a copy of the model's, written back on OK.
@MainActor @Observable
final class GoalsDraft {
    /// How many goals the user wants, 1...3. Goals past it are dropped (their name emptied) on OK.
    var count = 3
    var names = ["", "", ""]
    var descriptions = ["", "", ""]

    /// Copies the model's goals. A goal without a name is past the end.
    func load(from model: Model) {
        let goals = model.goals
        for i in 0..<3 {
            names[i] = goals[i].name
            descriptions[i] = goals[i].description
        }
        count = goals.goalCount
    }

    /// Writes the goals back to the model, emptying those past `count`.
    func save(to model: Model) {
        let goals = model.goals
        goals.goalCount = count
        for i in 0..<3 {
            goals[i] = .init(name: trimmed(names[i]), description: trimmed(descriptions[i]))
        }
    }

    var isValid: Bool { (0..<count).allSatisfy { !trimmed(names[$0]).isEmpty } }

    /// Whether a goal is one of the `count`. They are counted from 0.
    subscript(isUsed goal: Int) -> Bool { goal < count }

    private func trimmed(_ s: String) -> String {
        String(s.drop(while: \.isWhitespace).reversed().drop(while: \.isWhitespace).reversed())
    }
}

extension UIElement<GoalsDraft> {
    /// How many goals there are, and their names and descriptions.
    static func goals() -> UIElement {
        var goals: [UIElement] = []
        for goal in 0 ..< Palette.maxIndex {
            goals.append(.vStack(.goalFields, [
                .hStack(.goalName, [.empty.tag(.goal(goal), .dot), .textField(\.names[goal], placeholder: "Name")]),
                .hStack(.goalDescription, [.textField(\.descriptions[goal], placeholder: "Description")]),
            ]).enable(\.[isUsed: goal]))
        }
        return .vStack(.sections, [
            .hStack([
                .text("Goals", .heading), .hSpacer(),
                .text("How many", .info),
                .choice([("1", 1), ("2", 2), ("3", 3)], selection: \.count),
            ]),
            .vStack(.sections, goals),
            .hStack(.answers, [.dismiss(.cancel), .dismiss(.ok).enable(\.isValid)]).hAlign(.end),
        ])
    }
}
