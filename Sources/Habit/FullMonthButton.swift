import Jynx

/// One button standing for a whole month: a "bar code" with a band of colour for each day,
/// separated by narrow gaps. It takes all the width its container gives it.
///
/// The bands are drawn as plain rectangles rather than a texture. The Canvas gives every
/// polygon edge an anti-aliased 1-pixel fringe, so a gap narrower than a pixel still shows as
/// a darker seam at its true (fractional) position, and the bar stays crisp at any width or
/// display scale. A 1-pixel-tall texture would need mipmaps to do the same: with plain linear
/// filtering, shrinking it samples only two texels per pixel, so gaps flicker in and out.
@MainActor
final class FullMonthButton: Button {
    /// Gap between bands as a fraction of one day's width...
    static let gapFraction = 0.2
    /// ...but never wider than this, in points.
    static let maxGap = 2.0
    /// Space between the bands and the edge of the rounded background, in points.
    static let inset = 3.0
    /// Narrowest a day's band gets when the container gives no width to fill, in points.
    static let minPitch = 4.0
    /// Day slots in every bar, whatever the month's length, so days line up from bar to bar.
    static let slots = 31
    /// Width of the highlight outline while hovered and while pressed, in points.
    static let hoverOutline = 1.0
    static let pressedOutline = 2.5

    /// Day of year of the month's first day.
    let firstDay: Int
    /// Number of days in the month.
    let days: Int

    init(firstDay: Int, days: Int, action: @escaping @MainActor () -> Void = {}) {
        self.firstDay = firstDay
        self.days = days
        super.init(title: { "" }, style: .primary, action: action)
        padding = EdgeInsets(all: 0)
        cornerRadius = 6
        flex = 1  // fill the row it sits in
    }

    override func measureContent(_ available: Size) -> Size {
        let natural = Double(Self.slots) * Self.minPitch + 2 * Self.inset
        let width = available.width.isFinite ? max(natural, available.width) : natural
        return Size(width: width, height: DOYButton.shapeSize(theme: theme).height)  // same as a day button
    }

    override func draw(in canvas: Canvas) {
        let enabled = isEffectivelyEnabled
        let width = frame.width - 2 * Self.inset, height = frame.height - 2 * Self.inset
        let count = min(days, Self.slots)
        guard width > 0, height > 0, count > 0, let model = Habit.model else { return }

        // Every bar has `slots` slots so days line up from bar to bar; a shorter month's bar
        // (background and outline too) stops after its last day.
        let pitch = width / Double(Self.slots)
        let shape = Rect(x: frame.x, y: frame.y, width: Double(count) * pitch + 2 * Self.inset, height: frame.height)

        // Background: shows through the gaps and frames the bands.
        var back = theme.control.mixed(with: .black, 0.35)
        if !enabled { back = back.opacity(0.45) }
        canvas.fillRoundedRect(x: shape.x, y: shape.y, width: shape.width, height: shape.height,
                               radius: cornerRadius, color: back)

        // Each day owns `pitch` points; the band is that minus the gap, centred in its slot so
        // the outer edges keep half a gap like the inner ones. Positions stay fractional: the
        // fringe does the anti-aliasing.
        let x0 = frame.x + Self.inset, y0 = frame.y + Self.inset
        let gap = min(Self.maxGap, pitch * Self.gapFraction)
        for d in 0..<count {
            let doy = firstDay + d
            var color = Palette.color(index: model[doy])
            if model.isFuture(doy) { color = color.opacity(0.45) }
            canvas.fillRect(x: x0 + Double(d) * pitch + gap / 2, y: y0,
                            width: pitch - gap, height: height, color: color)
        }

        // Highlight: an outline just inside the shape, thicker while pressed.
        let outline = isPressed ? Self.pressedOutline : isHovered ? Self.hoverOutline : 0
        if outline > 0, enabled {
            let h = outline / 2  // the stroke is centred on the path
            canvas.strokeRoundedRect(x: shape.x + h, y: shape.y + h,
                                     width: shape.width - outline, height: shape.height - outline,
                                     radius: max(0, cornerRadius - h), color: theme.text, lineWidth: outline)
        }
    }
}
