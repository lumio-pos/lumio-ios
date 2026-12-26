import SwiftUI
import UIKit

/// A single-line field with its label above it. It is as wide as the space it gets.
///
/// An error takes the place of the helper, and says what is wrong and how to fix it. `disabled(_:)` disables the field,
/// and `focused(_:)` moves the focus.
public struct LumioTextField: View {
    public enum Size: Sendable, CaseIterable {
        /// 48 high.
        case medium
        /// 56 high.
        case large
    }

    private let label: String
    @Binding private var text: String
    private let size: Size
    private let placeholder: String?
    private let helper: String?
    private let error: String?
    private let isPassword: Bool
    private let leadingIcon: Image?
    private let trailingIcon: Image?
    private let keyboard: UIKeyboardType
    private let contentType: UITextContentType?
    private let returnKey: UIReturnKeyType
    private let onReturn: (() -> Void)?

    @State private var isPasswordShown = false
    @FocusState private var isFocused: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.scenePhase) private var scenePhase

    /// - Parameters:
    ///   - isPassword: Masks the text. An eye that shows and hides it takes the place of the trailing icon.
    ///   - contentType: What AutoFill offers.
    ///   - onReturn: Without it, the return key closes the keyboard.
    public init(
        _ label: String,
        text: Binding<String>,
        size: Size = .medium,
        placeholder: String? = nil,
        helper: String? = nil,
        error: String? = nil,
        isPassword: Bool = false,
        leadingIcon: Image? = nil,
        trailingIcon: Image? = nil,
        keyboard: UIKeyboardType = .default,
        contentType: UITextContentType? = nil,
        returnKey: UIReturnKeyType = .default,
        onReturn: (() -> Void)? = nil
    ) {
        self.label = label
        _text = text
        self.size = size
        self.placeholder = placeholder
        self.helper = helper
        self.error = error
        self.isPassword = isPassword
        self.leadingIcon = leadingIcon
        self.trailingIcon = trailingIcon
        self.keyboard = keyboard
        self.contentType = contentType
        self.returnKey = returnKey
        self.onReturn = onReturn
    }

    public var body: some View {
        // The library has no field that is disabled and in error.
        let error = isEnabled ? error : nil
        FieldFrame(
            label: label, size: size, helper: helper, error: error, isFocused: isFocused,
            leadingIcon: leadingIcon
        ) {
            FieldText(
                text: $text,
                traits: FieldTraits(
                    label: label, hint: error ?? helper, placeholder: placeholder,
                    isPassword: isPassword, keyboard: keyboard, contentType: contentType,
                    returnKey: returnKey, onReturn: onReturn
                ),
                isPasswordShown: isPasswordShown
            )
            .focused($isFocused)
        } trailing: {
            if isPassword {
                Eye(isPasswordShown: $isPasswordShown, size: size)
            } else if let trailingIcon {
                FieldIcon(image: trailingIcon, size: size)
            }
        }
        // iOS takes the picture for the app switcher after this.
        .onChange(of: isEnabled && scenePhase == .active) { _, canShow in
            if !canShow { isPasswordShown = false }
        }
        .onTapGesture { isFocused = true }
    }
}

/// The label, the box and the text under it, apart from what sets the focus, so that the preview can show every state.
private struct FieldFrame<Content: View, Trailing: View>: View {
    let label: String
    let size: LumioTextField.Size
    let helper: String?
    let error: String?
    let isFocused: Bool
    let leadingIcon: Image?
    @ViewBuilder let content: Content
    @ViewBuilder let trailing: Trailing

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: LumioRadius.radius12, style: .circular)
        VStack(alignment: .leading, spacing: LumioSpace.space8) {
            Text(label)
                .lumioTextStyle(LumioTypography.bodyM)
                .foregroundStyle(isEnabled ? LumioColors.textPrimary : LumioColors.textSecondary)
                // The field itself has the label.
                .accessibilityHidden(true)
            HStack(spacing: LumioSpace.space8) {
                if let leadingIcon {
                    FieldIcon(image: leadingIcon, size: size)
                }
                content.frame(maxWidth: .infinity, alignment: .leading)
                trailing
            }
            .padding(.horizontal, LumioSpace.space16)
            .padding(.vertical, LumioSpace.space4)
            .frame(minHeight: size.height)
            .background(isEnabled ? LumioColors.bgSurface : LumioColors.bgSubtle, in: shape)
            .overlay { shape.strokeBorder(borderColor, lineWidth: borderWidth) }
            .contentShape(shape)
            if let error {
                HStack(alignment: .top, spacing: LumioSpace.space4) {
                    ScaledIcon(
                        image: Image(.warningCircle), size: LumioSize.icon16,
                        relativeTo: LumioTypography.bodyM
                    )
                    .padding(.top, LumioSpace.space2)
                    Text(error).lumioTextStyle(LumioTypography.bodyM)
                }
                .foregroundStyle(LumioColors.statusErrorFg)
            } else if let helper {
                Text(helper)
                    .lumioTextStyle(LumioTypography.bodyM)
                    .foregroundStyle(secondaryColor(isEnabled))
            }
        }
        // In a low space, the texts would end in an ellipsis without this.
        .fixedSize(horizontal: false, vertical: true)
    }

    private var borderColor: Color {
        if !isEnabled { return LumioColors.borderDefault }
        if error != nil { return LumioColors.borderError }
        return isFocused ? LumioColors.borderFocus : LumioColors.borderControl
    }

    private var borderWidth: CGFloat {
        isEnabled && (error != nil || isFocused) ? 2 : 1
    }
}

private func secondaryColor(_ isEnabled: Bool) -> Color {
    isEnabled ? LumioColors.textSecondary : LumioColors.textDisabled
}

/// What the UIKit field takes over from the component.
private struct FieldTraits {
    var label = ""
    var hint: String?
    var placeholder: String?
    var isPassword = false
    var keyboard = UIKeyboardType.default
    var contentType: UITextContentType?
    var returnKey = UIReturnKeyType.default
    var onReturn: (() -> Void)?

    /// iOS would correct a password, an email or a user name, and start it with a capital.
    var isProse: Bool {
        !isPassword && keyboard == .default && contentType != .username
            && contentType != .emailAddress
    }
}

/// What was typed, or the placeholder.
private struct FieldText: View {
    @Binding var text: String
    let traits: FieldTraits
    let isPasswordShown: Bool

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn

    var body: some View {
        ZStack(alignment: .leading) {
            if text.isEmpty, let placeholder = traits.placeholder {
                // Not the placeholder of UIKit, because that is cut off at a large text size.
                Text(placeholder)
                    .lumioTextStyle(LumioTypography.bodyL)
                    .foregroundStyle(secondaryColor(isEnabled))
                    .accessibilityHidden(true)
            }
            // VoiceOver speaks each typed character of a field that is not secure. The field stays secure for it, and
            // the shown password is drawn in its place.
            let isDrawnInPlace = traits.isPassword && isPasswordShown && isVoiceOverOn
            FieldInputView(
                text: $text, traits: traits,
                isSecure: traits.isPassword && (!isPasswordShown || isVoiceOverOn),
                isDrawn: !isDrawnInPlace
            )
            if isDrawnInPlace {
                Text(text)
                    .lumioTextStyle(LumioTypography.bodyL)
                    .foregroundStyle(LumioColors.textPrimary)
                    .lineLimit(1)
                    // The end is where the person types.
                    .truncationMode(.head)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }
}

/// UIKit, because the fields of SwiftUI cannot show a password and hide it again: they would be two fields, and the
/// hidden one is emptied by the next key.
private struct FieldInputView: UIViewRepresentable {
    @Binding var text: String
    let traits: FieldTraits
    let isSecure: Bool
    /// When false, the field still takes the keys and the focus of VoiceOver.
    let isDrawn: Bool

    @Environment(\.legibilityWeight) private var legibilityWeight
    @ScaledMetric(relativeTo: LumioTypography.bodyL.relativeTo)
    private var fontSize = LumioTypography.bodyL.size

    func makeUIView(context: Context) -> FieldInput {
        let input = FieldInput()
        input.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        input.setContentHuggingPriority(.required, for: .vertical)
        return input
    }

    func updateUIView(_ input: FieldInput, context: Context) {
        let isEnabled = context.environment.isEnabled
        input.onChange = { [weak input] in
            if $0 != text { text = $0 }
            // A binding that refuses the change updates no view, and the field would keep what was typed.
            if let input, input.text != text { input.text = text }
        }
        input.isEnabled = isEnabled
        input.textColor =
            isDrawn
            ? UIColor(isEnabled ? LumioColors.textPrimary : LumioColors.textDisabled) : .clear
        input.tintColor = isDrawn ? UIColor(LumioColors.borderFocus) : .clear
        input.font = LumioTypography.bodyL.font(for: legibilityWeight).uiFont(size: fontSize)
        input.accessibilityLabel = traits.label
        input.accessibilityHint = traits.hint
        input.accessibilityPlaceholder = traits.placeholder
        input.isPassword = traits.isPassword
        input.keyboardType = traits.keyboard
        input.textContentType = traits.contentType
        input.returnKeyType = traits.returnKey
        input.onReturn = traits.onReturn
        input.autocorrectionType = traits.isProse ? .default : .no
        input.spellCheckingType = traits.isProse ? .default : .no
        input.autocapitalizationType = traits.isProse ? .sentences : .none
        // These would change the quotes, dashes and spaces of a password that is shown.
        input.smartQuotesType = traits.isProse ? .default : .no
        input.smartDashesType = traits.isProse ? .default : .no
        input.smartInsertDeleteType = traits.isProse ? .default : .no
        if input.text != text { input.text = text }
        input.setSecure(isSecure)
    }
}

final class FieldInput: UITextField, UITextFieldDelegate {
    var isPassword = false
    var accessibilityPlaceholder: String?
    var onChange: (String) -> Void = { _ in }
    var onReturn: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        delegate = self
        addAction(
            UIAction { [weak self] _ in self?.onChange(self?.text ?? "") }, for: .editingChanged)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used in a storyboard") }

    func setSecure(_ isSecure: Bool) {
        guard isSecureTextEntry != isSecure else { return }
        isSecureTextEntry = isSecure
        guard isSecure, isFirstResponder, let text, !text.isEmpty else { return }
        // UIKit empties a field that became secure at the next key. Typing the text again here takes that away.
        let selection = selectedTextRange
        self.text = ""
        insertText(text)
        selectedTextRange = selection
    }

    /// Never the plain password, also while it is shown.
    override var accessibilityValue: String? {
        get {
            guard let text, !text.isEmpty else { return accessibilityPlaceholder }
            return isPassword ? String(repeating: "•", count: text.count) : text
        }
        set {}
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if let onReturn { onReturn() } else { resignFirstResponder() }
        return false
    }
}

private struct Eye: View {
    @Binding var isPasswordShown: Bool
    let size: LumioTextField.Size

    var body: some View {
        Button {
            isPasswordShown.toggle()
        } label: {
            FieldIcon(image: Image(.eye), size: size)
        }
        .buttonStyle(EyeStyle())
        .accessibilityLabel(
            Text(verbatim: isPasswordShown ? "Sembunyikan kata sandi" : "Tampilkan kata sandi"))
    }
}

/// Takes only the room of the icon, as in the library. The touch area reaches out of it.
private struct EyeStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(LumioSpace.space12)
            .background {
                RoundedRectangle(cornerRadius: LumioRadius.radius12, style: .circular)
                    .fill(configuration.isPressed ? LumioColors.actionNeutralPressed : .clear)
                    .padding(LumioSpace.space4)
            }
            .contentShape(Rectangle())
            .padding(-LumioSpace.space12)
    }
}

private struct FieldIcon: View {
    let image: Image
    let size: LumioTextField.Size

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        ScaledIcon(image: image, size: size.iconSize, relativeTo: LumioTypography.bodyL)
            .foregroundStyle(secondaryColor(isEnabled))
    }
}

/// Grows with the text next to it.
private struct ScaledIcon: View {
    private let image: Image
    @ScaledMetric private var side: CGFloat

    init(image: Image, size: CGFloat, relativeTo style: LumioTextStyle) {
        self.image = image
        _side = ScaledMetric(wrappedValue: size, relativeTo: style.relativeTo)
    }

    var body: some View {
        image.resizable().scaledToFit().frame(width: side, height: side).accessibilityHidden(true)
    }
}

extension LumioTextField.Size {
    fileprivate var height: CGFloat {
        switch self {
        case .medium: LumioSize.control48
        case .large: LumioSize.control56
        }
    }

    fileprivate var iconSize: CGFloat {
        switch self {
        case .medium: LumioSize.icon20
        case .large: LumioSize.icon24
        }
    }
}

#Preview("States", traits: .sizeThatFitsLayout) {
    FieldStatesPreview()
}

#Preview("Largest text", traits: .sizeThatFitsLayout) {
    FieldStatesPreview().dynamicTypeSize(.accessibility5)
}

#Preview("Password") {
    @Previewable @State var email = "siti@warungsiti.example"
    @Previewable @State var password = "kopi-tubruk-pagi"
    VStack(spacing: LumioSpace.space16) {
        LumioTextField(
            "Email", text: $email, keyboard: .emailAddress, contentType: .username, returnKey: .next
        )
        LumioTextField(
            "Kata sandi", text: $password, isPassword: true, contentType: .password, returnKey: .go)
    }
    .padding(LumioSpace.space16)
}

/// Default, focused, error and disabled: empty, filled, and a password hidden and shown.
struct FieldStatesPreview: View {
    var body: some View {
        Grid(
            alignment: .topLeading, horizontalSpacing: LumioSpace.space24,
            verticalSpacing: LumioSpace.space24
        ) {
            ForEach(LumioTextField.Size.allCases, id: \.self) { size in
                row(size, text: "")
                row(size, text: "Isi kolom")
                row(size, text: "Isi kolom", password: false)
                row(size, text: "Isi kolom", password: true)
            }
        }
        .padding(LumioSpace.space24)
        .background(LumioColors.bgSurface)
    }

    /// - Parameter password: Whether the password is shown. Nil for a text.
    private func row(_ size: LumioTextField.Size, text: String, password: Bool? = nil) -> some View
    {
        GridRow {
            field(size, text, password)
            field(size, text, password, isFocused: true)
            field(size, text, password, error: "Teks bantuan")
            field(size, text, password).disabled(true)
        }
    }

    private func field(
        _ size: LumioTextField.Size, _ text: String, _ password: Bool?, isFocused: Bool = false,
        error: String? = nil
    ) -> some View {
        FieldFrame(
            label: "Label", size: size, helper: nil, error: error, isFocused: isFocused,
            leadingIcon: nil
        ) {
            FieldText(
                text: .constant(text),
                traits: FieldTraits(placeholder: "Placeholder", isPassword: password != nil),
                isPasswordShown: password == true
            )
        } trailing: {
            if let password { Eye(isPasswordShown: .constant(password), size: size) }
        }
        .frame(width: 240)
    }
}
