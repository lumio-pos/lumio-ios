import SwiftUI

/// Triggers an action. One primary button per screen. A danger button is only for an action that cannot be undone, and
/// the screen asks for confirmation first.
///
/// While it is loading, the button ignores taps and shows a spinner in place of the icons. `disabled(_:)` disables it.
///
/// The focused state of the library is left out, because a SwiftUI button on iOS never gets the focus of a `FocusState`.
public struct LumioButton: View {
    public enum Variant: Sendable, CaseIterable {
        case primary, secondary, ghost, danger
    }

    public enum Size: Sendable, CaseIterable {
        /// 48 high.
        case medium
        /// 56 high.
        case large
    }

    private let face: ButtonFace
    private let action: () -> Void

    /// - Parameter fillsWidth: Whether the button is as wide as the space it gets, or as wide as its label needs.
    public init(
        _ label: String,
        variant: Variant = .primary,
        size: Size = .medium,
        isLoading: Bool = false,
        fillsWidth: Bool = false,
        leadingIcon: Image? = nil,
        trailingIcon: Image? = nil,
        action: @escaping () -> Void
    ) {
        face = ButtonFace(
            label: label, variant: variant, size: size, isLoading: isLoading,
            fillsWidth: fillsWidth,
            leadingIcon: leadingIcon, trailingIcon: trailingIcon)
        self.action = action
    }

    public var body: some View {
        Button(face.label, action: action)
            .buttonStyle(FaceStyle(face: face))
            .accessibilityValue(Text(verbatim: face.isLoading ? "Memuat" : ""))
            .disabled(face.isLoading)
    }
}

private struct FaceStyle: ButtonStyle {
    let face: ButtonFace

    func makeBody(configuration: Configuration) -> some View {
        var face = face
        face.isPressed = configuration.isPressed
        return face
    }
}

/// How the button looks in each state, apart from what puts it there, so that the preview can show every state.
private struct ButtonFace: View {
    let label: String
    let variant: LumioButton.Variant
    let size: LumioButton.Size
    var isLoading = false
    var fillsWidth = false
    var leadingIcon: Image?
    var trailingIcon: Image?
    var isPressed = false

    @Environment(\.isEnabled) private var isEnabled
    @ScaledMetric(relativeTo: LumioTypography.label.relativeTo) private var iconScale: CGFloat = 1

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: LumioRadius.radius12, style: .circular)
        HStack(spacing: LumioSpace.space8) {
            if isLoading {
                icon(Spinner())
            } else if let leadingIcon {
                icon(leadingIcon.resizable())
            }
            Text(label)
                .lumioTextStyle(size.labelStyle)
                .multilineTextAlignment(.center)
            if !isLoading, let trailingIcon {
                icon(trailingIcon.resizable())
            }
        }
        .foregroundStyle(contentColor)
        .padding(.horizontal, size.sidePadding)
        // Keeps a label of several lines off the edge. One line fits the height of the size.
        .padding(.vertical, LumioSpace.space4)
        .frame(
            minWidth: LumioSpace.space64, maxWidth: fillsWidth ? .infinity : nil,
            minHeight: size.height
        )
        // The button grows with its label. In a low space, the label would end in an ellipsis without this.
        .fixedSize(horizontal: false, vertical: true)
        .background(fill, in: shape)
        .overlay {
            if variant == .secondary {
                shape.strokeBorder(
                    isEnabled ? LumioColors.borderControl : LumioColors.borderDefault)
            }
        }
        .contentShape(shape)
    }

    private func icon(_ image: some View) -> some View {
        image
            .scaledToFit()
            .frame(width: size.iconSize * iconScale, height: size.iconSize * iconScale)
            .accessibilityHidden(true)
    }

    private var fill: Color {
        if !isEnabled { return variant.disabledFill }
        return isPressed ? variant.pressedFill : variant.fill
    }

    private var contentColor: Color {
        if isLoading { return LumioColors.textSecondary }
        return isEnabled ? variant.content : LumioColors.textDisabled
    }
}

private struct Spinner: View {
    var body: some View {
        TimelineView(.animation) { context in
            let turns = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(
                dividingBy: 1)
            Image(.circleNotch).resizable().rotationEffect(.degrees(360 * turns))
        }
    }
}

extension LumioButton.Variant {
    fileprivate var fill: Color {
        switch self {
        case .primary: LumioColors.actionPrimary
        case .secondary: LumioColors.bgSurface
        case .ghost: .clear
        case .danger: LumioColors.actionDanger
        }
    }

    fileprivate var pressedFill: Color {
        switch self {
        case .primary: LumioColors.actionPrimaryPressed
        case .secondary, .ghost: LumioColors.actionNeutralPressed
        case .danger: LumioColors.actionDangerPressed
        }
    }

    fileprivate var disabledFill: Color {
        switch self {
        case .primary, .danger: LumioColors.actionDisabled
        case .secondary, .ghost: fill
        }
    }

    fileprivate var content: Color {
        switch self {
        case .primary: LumioColors.textOnPrimary
        case .secondary, .ghost: LumioColors.textPrimary
        case .danger: LumioColors.textOnDanger
        }
    }
}

extension LumioButton.Size {
    fileprivate var height: CGFloat {
        switch self {
        case .medium: LumioSize.control48
        case .large: LumioSize.control56
        }
    }

    fileprivate var sidePadding: CGFloat {
        switch self {
        case .medium: LumioSpace.space20
        case .large: LumioSpace.space24
        }
    }

    fileprivate var iconSize: CGFloat {
        switch self {
        case .medium: LumioSize.icon20
        case .large: LumioSize.icon24
        }
    }

    fileprivate var labelStyle: LumioTextStyle {
        switch self {
        case .medium: LumioTypography.label
        case .large: LumioTypography.titleM
        }
    }
}

#Preview("States", traits: .sizeThatFitsLayout) {
    ButtonStatesPreview()
}

#Preview("Largest text", traits: .sizeThatFitsLayout) {
    ButtonStatesPreview().dynamicTypeSize(.accessibility5)
}

/// Default, pressed, disabled, loading, and default with both icons.
private struct ButtonStatesPreview: View {
    var body: some View {
        Grid(
            alignment: .leading, horizontalSpacing: LumioSpace.space24,
            verticalSpacing: LumioSpace.space24
        ) {
            ForEach(LumioButton.Variant.allCases, id: \.self) { variant in
                ForEach(LumioButton.Size.allCases, id: \.self) { size in
                    let face = ButtonFace(label: "Tombol", variant: variant, size: size)
                    GridRow {
                        face
                        with(face) { $0.isPressed = true }
                        face.disabled(true)
                        with(face) { $0.isLoading = true }.disabled(true)
                        with(face) {
                            $0.leadingIcon = Image(.circleNotch)
                            $0.trailingIcon = Image(.circleNotch)
                        }
                    }
                }
            }
        }
        .fixedSize()
        .padding(LumioSpace.space24)
        .background(LumioColors.bgSurface)
    }

    private func with(_ face: ButtonFace, _ change: (inout ButtonFace) -> Void) -> ButtonFace {
        var face = face
        change(&face)
        return face
    }
}
