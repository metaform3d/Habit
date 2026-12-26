import Jynx
import JynxUI2

enum Palette {
    static let orange = Color(hex: 0xF0B018)
    static let green = Color(hex: 0x18F079)
    static let blue = Color(hex: 0x1888F0)
    static let unset = Color(hex: 0x534B58)
    static let danger = Color(hex: 0xE8736C)

    static let maxIndex = 3
    /// The colour of a mark: 0 for none, or a goal from 1.
    static func color(index: Int) -> Color {
        switch index {
        case 1: Palette.green
        case 2: Palette.orange
        case 3: Palette.blue
        default: Palette.unset
        }
    }
}

/// What the parts of the layouts are.
extension StyleTag {
    static let page = StyleTag("page")
    static let title = StyleTag("title")
    static let info = StyleTag("info")
    /// On a button for something that can't be undone.
    static let danger = StyleTag("danger")
    /// How each goal is going.
    static let summary = StyleTag("summary")
    static let separator = StyleTag("separator")
    /// Something in the colour of a goal, from 0.
    static func goal(_ goal: Int) -> StyleTag { StyleTag("goal \(goal)") }
    /// A dot in the colour of the text around it.
    static let dot = StyleTag("dot")

    /// All months under each other.
    static let year = StyleTag("year")
    /// The days of one month, in a row.
    static let days = StyleTag("days")
    /// One day, as a button.
    static let day = StyleTag("day")
    /// One month as a calendar page.
    static let month = StyleTag("month")
    /// On a day there, where a finger has to hit it.
    static let inMonth = StyleTag("inMonth")
    /// One month as a bar.
    static let bar = StyleTag("bar")

    static let dialog = StyleTag("dialog")
    /// The space to keep around a dialog.
    static let margin = StyleTag("margin")
    static let heading = StyleTag("heading")
    static let sections = StyleTag("sections")
    /// The buttons at the end of a dialog.
    static let answers = StyleTag("answers")
    /// A goal's name and description in a dialog.
    static let goalFields = StyleTag("goalFields")
    static let goalName = StyleTag("goalName")
    static let goalDescription = StyleTag("goalDescription")
}

/// What they look like.
extension StyleSheet {
    static func app(_ theme: Theme) -> StyleSheet {
        let day = DayFace.size(theme)
        var sheet = StyleSheet(theme)
        sheet.add(.page) { $0.padding = EdgeInsets(all: 20) }
        sheet.add(.title) { $0.text.size = 22 }
        sheet.add(.info) { $0.text.color = theme.mutedText }
        sheet.add(.danger) { $0.fill = Palette.danger }
        sheet.add(.summary) { $0.padding = EdgeInsets(all: 15); $0.outline = Outline(theme.border); $0.cornerRadius = 10 }
        sheet.add(.separator) { $0.minSize = Size(width: 3, height: 22); $0.fill = theme.border }
        for goal in 0 ..< Palette.maxIndex {
            sheet.add(.goal(goal)) { $0.text.color = Palette.color(index: goal + 1) }
        }
        sheet.add(.dot) { $0.minSize = Size(width: 12, height: 12); $0.fill = $0.text.color; $0.cornerRadius = .infinity }

        sheet.add(.year) { $0.gap = Size(width: 12, height: 8) }
        sheet.add(.days) { $0.gap.width = 2 }
        sheet.add(.day) { $0.minSize = day; $0.text.size = DayFace.fontSize }
        sheet.add(.bar) { $0.minSize.height = day.height; $0.cornerRadius = 6 }
        sheet.add(.month) { $0.gap = Size(width: 8, height: 8) }
        // As large as lets a week fit the narrowest phones: 7 days, 6 gaps, and the dialog's edges make 360.
        sheet.addForTouch(.month) { $0.gap = Size(width: 2, height: 2) }
        sheet.addForTouch(.inMonth) { $0.minSize = Size(width: 44, height: 44 / DayFace.flatness); $0.text.size = 24 }

        sheet.add(.dialog) {
            $0.padding = EdgeInsets(all: 20)
            $0.fill = theme.surface
            $0.outline = Outline(theme.border)
            $0.cornerRadius = 12
        }
        sheet.addForTouch(.dialog) { $0.padding = EdgeInsets(all: 12) }
        sheet.add(.margin) { $0.padding = EdgeInsets(all: 16) }
        sheet.addForTouch(.margin) { $0.padding = EdgeInsets(all: 8) }
        sheet.add(.heading) { $0.text.size = 18 }
        sheet.add(.sections) { $0.gap.height = 14 }
        sheet.add(.answers) { $0.gap.width = 12 }
        sheet.add(.goalFields) { $0.gap.height = 6 }
        sheet.add(.goalName) { $0.gap.width = 10 }
        sheet.add(.goalDescription) { $0.padding.left = 22 }  // under the name, past the dot
        return sheet
    }
}
