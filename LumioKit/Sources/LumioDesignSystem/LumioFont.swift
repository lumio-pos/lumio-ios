import CoreText
import SwiftUI
import UIKit

/// Plus Jakarta Sans, bundled with this module. The raw value is the name inside the font file and the name of the file.
enum LumioFont: String, CaseIterable {
    case regular = "PlusJakartaSans-Regular"
    case semiBold = "PlusJakartaSans-SemiBold"
    case bold = "PlusJakartaSans-Bold"

    /// Ascent plus descent, as a multiple of the font size.
    static let heightRatio: CGFloat = 1.26

    /// For people who turn on Bold Text. iOS makes only its own font bolder.
    var bolder: LumioFont {
        switch self {
        case .regular: .semiBold
        case .semiBold, .bold: .bold
        }
    }

    /// iOS finds the fonts of an app through its Info.plist, but not those of a package.
    /// Registering them on first use keeps the apps and the previews free of a setup call.
    private static let registration: Void = {
        for font in allCases {
            guard let url = Bundle.module.url(forResource: font.rawValue, withExtension: "ttf"),
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            else {
                // Without the font, iOS draws the text in the system font.
                assertionFailure("\(font.rawValue) is not registered")
                continue
            }
        }
    }()

    /// Tabular figures, so that prices and totals line up.
    func font(size: CGFloat, relativeTo textStyle: Font.TextStyle) -> Font {
        Self.registration
        return .custom(rawValue, size: size, relativeTo: textStyle).monospacedDigit()
    }

    /// The same font for a UIKit view. It does not grow with the text size of the device.
    func uiFont(size: CGFloat) -> UIFont {
        Self.registration
        let tabularFigures: [UIFontDescriptor.FeatureKey: Int] = [
            .type: kNumberSpacingType, .selector: kMonospacedNumbersSelector,
        ]
        let descriptor = UIFontDescriptor(name: rawValue, size: size)
            .addingAttributes([.featureSettings: [tabularFigures]])
        return UIFont(descriptor: descriptor, size: size)
    }
}
