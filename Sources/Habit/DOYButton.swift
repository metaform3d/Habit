import Jynx

/// A round button showing `face`; pressing it prints `value`.
///
/// Every `DOYButton` is the same size: just wide enough for a two-digit number, shaped as a
/// circle with its left and right sides cut flat.
@MainActor
final class DOYButton: Button {
    /// Text size of the face, in points.
    static let fontSize = 20.0
    /// Space between the widest two-digit number and each flat side, in points.
    static let sideMargin = 6.0
    /// Width of the flat-sided shape as a fraction of the full circle's diameter.
    static let flatness = 0.82

    let face: Int
    let index: Int

    init(face: Int, index: Int) {
        self.face = face
        self.index = index
        super.init(title: { String(face) }, style: .primary) { 
            Habit.model?.cycle(index)
        }
        if (Habit.model?.doyToday ?? 1000) < index {
            self.disabled(when: { true })
        }
        padding = EdgeInsets(all: 0)
    }

    /// Width and height of the shape, the same for every button.
    private var shapeSize: Size { Self.shapeSize(theme: theme) }

    /// Width and height of the shape drawn with `theme`'s font.
    static func shapeSize(theme: Theme) -> Size {
        let digits = (0...9).map { theme.font.width(of: "\($0)\($0)", size: fontSize) }.max() ?? 0
        let width = digits + 2 * sideMargin
        return Size(width: width, height: width / flatness)
    }

    override var showsFocusRing: Bool { false }  // drawn around the shape instead

    override func measureContent(_ available: Size) -> Size { shapeSize }

    /// The circle of `diameter` around the frame's centre, cut flat at ±`width`/2.
    private func shape(width: Double, diameter: Double) -> Path {
        let cx = frame.x + frame.width / 2, cy = frame.y + frame.height / 2
        let r = diameter / 2
        let a = acos(min(1, width / 2 / r))  // angle of the flat side's ends, from horizontal
        return Path { p in
            p.arc(centerX: cx, centerY: cy, radius: r, start: a, end: .pi - a)                // bottom
            p.arc(centerX: cx, centerY: cy, radius: r, start: .pi + a, end: 2 * .pi - a)      // top
            p.close()
        }
    }

    override func draw(in canvas: Canvas) {
        let t = theme
        let size = shapeSize
        let enabled = isEffectivelyEnabled
        var fill = Palette.color(index: Habit.model?[index] ?? 0)
        fill = fill.mixed(with: .black, isPressed ? 0.2 : isHovered ? 0.1 : 0)
        var text = t.onAccent
        if !enabled { fill = fill.opacity(0.45); text = text.opacity(0.5) }

        canvas.fill(shape(width: size.width, diameter: size.height), color: fill)
        if isFocused, root?.focusVisible == true {
            canvas.stroke(shape(width: size.width + 5, diameter: size.height + 5), color: t.focusRing, lineWidth: 2)
        }
        canvas.fillText(String(face), x: frame.x + frame.width / 2, y: frame.y + frame.height / 2,
                        size: Self.fontSize, color: text, font: t.font, align: .center, baseline: .middle)
    }
}
