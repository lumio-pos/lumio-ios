import SwiftUI

/// A text style of the Lumio Design System. A view takes it with `lumioTextStyle(_:)`.
public struct LumioTextStyle: Sendable {
    let font: LumioFont
    let size: CGFloat
    let lineHeight: CGFloat
    /// The iOS text style whose growth with the text size of the device this one follows.
    let relativeTo: Font.TextStyle
}

extension View {
    /// Sets the font, the line height and tabular figures.
    public func lumioTextStyle(_ style: LumioTextStyle) -> some View {
        modifier(LumioTextStyleModifier(style: style))
    }
}

private struct LumioTextStyleModifier: ViewModifier {
    @Environment(\.legibilityWeight) private var legibilityWeight
    /// What the line height adds to the height of the font. Below zero when the style is tighter than the font.
    @ScaledMetric private var extraHeight: CGFloat
    private let style: LumioTextStyle

    init(style: LumioTextStyle) {
        self.style = style
        _extraHeight = ScaledMetric(
            wrappedValue: style.lineHeight - LumioFont.heightRatio * style.size,
            relativeTo: style.relativeTo
        )
    }

    func body(content: Content) -> some View {
        let font = legibilityWeight == .bold ? style.font.bolder : style.font
        content
            .font(font.font(size: style.size, relativeTo: style.relativeTo))
            .lineSpacing(max(0, extraHeight))
            .padding(.vertical, extraHeight / 2)
    }
}
