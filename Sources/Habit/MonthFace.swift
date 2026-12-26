import Jynx
import JynxUI2

/// One button standing for a whole month: a "bar code" with a band of colour for each day,
/// separated by narrow gaps. It takes all the width there is.
///
/// The bands are drawn as plain rectangles rather than a texture. The canvas gives every
/// polygon edge an anti-aliased 1-pixel fringe, so a gap narrower than a pixel still shows as
/// a darker seam at its true (fractional) position, and the bar stays crisp at any width or
/// display scale. A 1-pixel-tall texture would need mipmaps to do the same: with plain linear
/// filtering, shrinking it samples only two texels per pixel, so gaps flicker in and out.
struct MonthFace: ButtonFace {
    /// Gap between bands as a fraction of one day's width...
    static let gapFraction = 0.2
    /// ...but never wider than this, in points.
    static let maxGap = 2.0
    /// Space between the bands and the edge of the rounded background, in points.
    static let inset = 3.0
    /// Narrowest a day's band gets, in points.
    static let minPitch = 4.0
    /// Day slots in every bar, whatever the month's length, so days line up from bar to bar.
    static let slots = 31
    /// Width of the highlight outline while hovered and while pressed, in points.
    static let hoverOutline = 1.0
    static let pressedOutline = 2.5

    /// The month's days, by day of the year.
    let days: Range<Int>

    var width: Extent { Extent(min: Double(Self.slots) * Self.minPitch + 2 * Self.inset, stretch: Stretch()) }

    func draw(_ model: Model, _ state: ControlState, in bounds: Rect, on canvas: SharedCanvas) {
        let radius = state.style.cornerRadius
        // A shorter month's bar (background and outline too) stops after its last day.
        let pitch = (bounds.width - 2 * Self.inset) / Double(Self.slots)
        let shape = Rect(x: bounds.x, y: bounds.y, width: Double(days.count) * pitch + 2 * Self.inset, height: bounds.height)

        // Background: shows through the gaps and frames the bands.
        canvas.fillRoundedRect(x: shape.x, y: shape.y, width: shape.width, height: shape.height,
                               radius: radius, color: state.theme.control.mixed(with: .black, 0.35))

        // Each day owns `pitch` points; the band is that minus the gap, centred in its slot so
        // the outer edges keep half a gap like the inner ones. Positions stay fractional: the
        // fringe does the anti-aliasing.
        let gap = min(Self.maxGap, pitch * Self.gapFraction)
        for (slot, doy) in days.enumerated() {
            let color = Palette.color(index: model[doy])
            canvas.fillRect(x: shape.x + Self.inset + Double(slot) * pitch + gap / 2, y: shape.y + Self.inset,
                            width: pitch - gap, height: shape.height - 2 * Self.inset,
                            color: model[hasCome: doy] ? color : color.opacity(0.45))
        }

        // Highlight: an outline just inside the shape, thicker while pressed.
        let outline = state.isPressed ? Self.pressedOutline : state.isHovered ? Self.hoverOutline : 0
        if outline > 0 {
            let h = outline / 2  // the stroke is centred on the path
            canvas.strokeRoundedRect(x: shape.x + h, y: shape.y + h, width: shape.width - outline, height: shape.height - outline,
                                     radius: max(0, radius - h), color: state.theme.text, lineWidth: outline)
        }
    }
}
