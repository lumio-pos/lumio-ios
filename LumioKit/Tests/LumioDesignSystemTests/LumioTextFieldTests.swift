import SwiftUI
import Testing
import UIKit

@testable import LumioDesignSystem

@MainActor
struct LumioTextFieldTests {
    /// The heights of the component in Figma.
    @Test(arguments: [
        (LumioTextField.Size.medium, nil, 76), (.medium, "Teks bantuan", 104),
        (.large, nil, 84), (.large, "Teks bantuan", 112),
    ])
    func hasTheHeightOfTheLibrary(size: LumioTextField.Size, error: String?, expected: CGFloat) {
        for text in ["", "Isi kolom"] {
            let field = LumioTextField(
                "Label", text: .constant(text), size: size, placeholder: "Placeholder", error: error
            )
            #expect(abs(height(of: field) - expected) < 1)
        }
    }

    @Test
    func anErrorTakesThePlaceOfTheHelper() {
        let helper = LumioTextField("Label", text: .constant(""), helper: "Teks bantuan")
        let both = LumioTextField(
            "Label", text: .constant(""), helper: "Teks bantuan", error: "Teks bantuan")
        #expect(height(of: helper) == height(of: both))
    }

    @Test
    func aDisabledFieldShowsNoError() {
        let field = LumioTextField("Label", text: .constant(""), error: "Teks bantuan")
        #expect(height(of: field.disabled(true)) < height(of: field))
    }

    @Test
    func aLongPlaceholderIsNotCutOffAtTheLargestTextSize() {
        let field = LumioTextField(
            "Email", text: .constant(""), placeholder: "Contoh: siti@warungsiti.example"
        )
        .dynamicTypeSize(.accessibility5)
        #expect(height(of: field) > 1.4 * height(of: field, width: 2000))
    }

    /// SwiftUI draws the placeholder, and UIKit the typed text.
    @Test(arguments: [DynamicTypeSize.large, .accessibility5])
    func theTypedTextHasTheFontOfThePlaceholder(textSize: DynamicTypeSize) throws {
        let input = try input(
            of: LumioTextField("Nama", text: .constant("Kopi")).dynamicTypeSize(textSize))
        let typed = ("Kopi" as NSString).size(withAttributes: [.font: try #require(input.font)])
        let drawn = fittingSize(
            of: Text("Kopi").lumioTextStyle(LumioTypography.bodyL).dynamicTypeSize(textSize))
        #expect(abs(typed.width - drawn.width) < 0.5)
    }

    @Test
    func voiceOverGetsTheLabelTheValueAndTheError() throws {
        let input = try input(
            of: LumioTextField(
                "Email", text: .constant("siti"), helper: "Email usaha", error: "Isi email lengkap")
        )
        #expect(input.accessibilityLabel == "Email")
        #expect(input.accessibilityValue == "siti")
        #expect(input.accessibilityHint == "Isi email lengkap")
    }

    @Test
    func voiceOverNeverGetsThePassword() throws {
        let input = try input(
            of: LumioTextField("Kata sandi", text: .constant("rahasia"), isPassword: true))
        #expect(input.isSecureTextEntry)
        #expect(input.accessibilityValue == "•••••••")
        input.setSecure(false)
        #expect(input.accessibilityValue == "•••••••")
    }

    @Test
    func aPasswordThatIsHiddenAgainKeepsItsText() throws {
        var text = "rahasia"
        let password = Binding(get: { text }, set: { text = $0 })
        let input = try input(
            of: LumioTextField("Kata sandi", text: password, isPassword: true))
        try #require(input.becomeFirstResponder())
        input.setSecure(false)
        input.setSecure(true)
        input.insertText("1")
        #expect(input.text == "rahasia1")
        #expect(text == "rahasia1")
    }

    @Test
    func onlyProseIsCorrectedAndCapitalized() throws {
        let name = try input(of: LumioTextField("Nama", text: .constant("")))
        let email = try input(
            of: LumioTextField("Email", text: .constant(""), keyboard: .emailAddress))
        let userName = try input(
            of: LumioTextField("Nama pengguna", text: .constant(""), contentType: .username))
        let password = try input(
            of: LumioTextField("Kata sandi", text: .constant(""), isPassword: true))
        #expect(name.autocapitalizationType == .sentences)
        for input in [email, userName, password] {
            #expect(input.autocorrectionType == .no)
            #expect(input.autocapitalizationType == .none)
            #expect(input.smartQuotesType == .no)
            #expect(input.smartDashesType == .no)
        }
    }

    @Test
    func showsOnlyWhatTheBindingTakes() throws {
        var pin = "123456"
        let binding = Binding(get: { pin }, set: { pin = String($0.prefix(6)) })
        let input = try input(of: LumioTextField("PIN", text: binding))
        try #require(input.becomeFirstResponder())
        input.insertText("7")
        #expect(input.text == "123456")
    }

    @Test
    func theReturnKeyCallsTheAction() throws {
        var calls = 0
        let input = try input(of: LumioTextField("Email", text: .constant("")) { calls += 1 })
        #expect(input.delegate?.textFieldShouldReturn?(input) == false)
        #expect(calls == 1)
    }

    private func height(of view: some View, width: CGFloat = 240) -> CGFloat {
        fittingSize(of: view, in: CGSize(width: width, height: 2000)).height
    }

    /// The UIKit field inside the component, in a window, because it takes the keys only there.
    private func input(of field: some View) throws -> FieldInput {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 370, height: 800))
        window.rootViewController = UIHostingController(rootView: field)
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        return try #require(firstInput(in: window))
    }

    private func firstInput(in view: UIView) -> FieldInput? {
        (view as? FieldInput) ?? view.subviews.lazy.compactMap(firstInput).first
    }
}
