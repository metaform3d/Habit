import Jynx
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

    private func trimmed(_ s: String) -> String {
        String(s.drop(while: \.isWhitespace).reversed().drop(while: \.isWhitespace).reversed())
    }
}

@MainActor
struct GoalsDialog {
    static let name = "goals"

    let context: AppContext
    let draft = GoalsDraft()

    init(context: AppContext) {
        self.context = context
        context.addModalLayer(GoalsDialog.name) { [context, draft] in
            UILayer(context: context, theme: .dark, opaque: false) {
                VStack(alignment: .center, justify: .center) {
                    VStack(spacing: 14) {
                        HStack {
                            Label("Goals").font(size: 18)
                            Spacer()
                            Label("How many").foreground(\.mutedText)
                            Choice([("1", 1), ("2", 2), ("3", 3)], selection: Binding(draft, \.count))
                        }
                        for i in 0..<3 {
                            VStack(spacing: 6) {
                                HStack(spacing: 10) {
                                    Circle().fill(Palette.color(index: i + 1)).frame(width: 12, height: 12)
                                    TextField(text: Binding(get: { draft.names[i] }, set: { draft.names[i] = $0 }),
                                              placeholder: "Name").flex(1)
                                }
                                HStack {
                                    TextField(text: Binding(get: { draft.descriptions[i] }, set: { draft.descriptions[i] = $0 }),
                                              placeholder: "Description").flex(1)
                                }
                                .padding(EdgeInsets(top: 0, left: 22, bottom: 0, right: 0))  // under the name
                            }
                            .disabled(when: { i >= draft.count })
                        }
                        HStack { Spacer(); DismissButtons().okDisabled(when: { !draft.isValid }) }
                    }
                    .padding(20).frame(width: 520).background(\.surface, cornerRadius: 12).border(\.border)
                }.padding(16)
            }
        }
    }

    func show(model: Model) {
        draft.load(from: model)
        context.showModalLayer(GoalsDialog.name, [.fade, .blur]) { result in
            if result == .ok { draft.save(to: model) }
        }
    }
}
