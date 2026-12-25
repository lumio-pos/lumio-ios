import SwiftUI
import Testing
import UIKit

@testable import LumioDesignSystem

@MainActor
struct LumioTextStyleTests {
    nonisolated static let styles = [
        "display": LumioTypography.display,
        "headline": LumioTypography.headline,
        "titleL": LumioTypography.titleL,
        "titleM": LumioTypography.titleM,
        "titleS": LumioTypography.titleS,
        "bodyL": LumioTypography.bodyL,
        "bodyM": LumioTypography.bodyM,
        "label": LumioTypography.label,
        "caption": LumioTypography.caption,
    ]

    /// Long enough for the weights of the font to differ by more than a point in width.
    private static let sentence = "Total pembayaran hari ini"

    @Test(arguments: styles)
    func drawsInPlusJakartaSans(name: String, style: LumioTextStyle) throws {
        let expected = try width(of: Self.sentence, in: style.font, size: style.size)
        #expect(abs(size(of: Self.sentence, in: style).width - expected) < 0.5)
    }

    @Test(arguments: [
        (LumioTypography.bodyL, LumioFont.semiBold),
        (LumioTypography.label, LumioFont.bold),
        (LumioTypography.display, LumioFont.bold),
    ])
    func followsTheBoldTextSetting(style: LumioTextStyle, font: LumioFont) throws {
        let view = Text(Self.sentence).lumioTextStyle(style).fixedSize()
            .environment(\.legibilityWeight, .bold)
        let expected = try width(of: Self.sentence, in: font, size: style.size)
        #expect(abs(size(of: view).width - expected) < 0.5)
    }

    @Test(arguments: styles)
    func figuresHaveEqualWidth(name: String, style: LumioTextStyle) {
        #expect(size(of: "1111", in: style).width == size(of: "8888", in: style).width)
    }

    @Test(arguments: styles)
    func oneLineHasTheLineHeight(name: String, style: LumioTextStyle) {
        #expect(abs(size(of: "Lumio", in: style).height - style.lineHeight) < 1)
    }

    /// `display` and `label` are tighter than the font, and SwiftUI does not move lines closer together.
    @Test(arguments: styles.filter { !["display", "label"].contains($0.key) })
    func severalLinesHaveTheLineHeight(name: String, style: LumioTextStyle) {
        #expect(abs(size(of: "Lumio\nLumio\nLumio", in: style).height - 3 * style.lineHeight) < 1.5)
    }

    @Test(arguments: styles)
    func growsWithTheTextSizeOfTheDevice(name: String, style: LumioTextStyle) {
        let normal = size(of: "Lumio", in: style)
        let large = size(of: "Lumio", in: style, at: .accessibility3)
        #expect(large.width > normal.width)
        #expect(large.height > normal.height)
    }

    private func size(
        of text: String, in style: LumioTextStyle, at textSize: DynamicTypeSize = .large
    ) -> CGSize {
        size(of: Text(text).lumioTextStyle(style).fixedSize().dynamicTypeSize(textSize))
    }

    private func size(of view: some View) -> CGSize {
        UIHostingController(rootView: view)
            .sizeThatFits(in: CGSize(width: 2000, height: 2000))
    }

    private func width(of text: String, in font: LumioFont, size: CGFloat) throws -> CGFloat {
        // UIKit finds the font only after its first use has registered it.
        _ = font.font(size: size, relativeTo: .body)
        let font = try #require(UIFont(name: font.rawValue, size: size))
        return (text as NSString).size(withAttributes: [.font: font]).width
    }
}
