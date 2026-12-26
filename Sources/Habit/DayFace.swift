import Jynx
import JynxUI2

/// A day of the year as a round button, in the colour of its mark.
///
/// Every day is the same size: just wide enough for a two-digit number, shaped as a circle with
/// its left and right sides cut flat.
struct DayFace: ButtonFace {
    /// Text size of the number, in points.
    nonisolated static let fontSize = 20.0
    /// Space between the widest two-digit number and each flat side, in points.
    nonisolated static let sideMargin = 6.0
    /// Width of the flat-sided shape as a fraction of the full circle's diameter.
    nonisolated static let flatness = 0.82

    /// The day of the year, from 1.
    let doy: Int
    /// The day of the month.
    let number: Int

    /// Width and height of the shape drawn with `theme`'s font.
    nonisolated static func size(_ theme: Theme) -> Size {
        let digits = (0...9).map { theme.font.width(of: "\($0)\($0)", size: fontSize) }.max() ?? 0
        let width = digits + 2 * sideMargin
        return Size(width: width, height: width / flatness)
    }

    func draw(_ model: Model, _ state: ControlState, in bounds: Rect, on canvas: SharedCanvas) {
        let x = bounds.x + bounds.width / 2, y = bounds.y + bounds.height / 2
        let radius = bounds.height / 2
        let angle = acos(min(1, bounds.width / 2 / radius))  // of the flat side's ends, from horizontal
        let shape = Path { p in
            p.arc(centerX: x, centerY: y, radius: radius, start: angle, end: .pi - angle)            // bottom
            p.arc(centerX: x, centerY: y, radius: radius, start: .pi + angle, end: 2 * .pi - angle)  // top
            p.close()
        }
        canvas.fill(shape, color: state.shaded(Palette.color(index: model[doy])))
        canvas.fillText("\(number)", x: x, y: y, size: state.style.text.size, color: state.dimmed(state.theme.onAccent),
                        font: state.style.text.font, align: .center, baseline: .middle)
    }
}
