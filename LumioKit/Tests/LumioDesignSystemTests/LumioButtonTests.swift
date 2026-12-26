import LumioDesignSystem
import SwiftUI
import Testing

@MainActor
struct LumioButtonTests {
    /// The widths and heights of the component in Figma, with the label "Tombol".
    @Test(arguments: [
        (LumioButton.Size.medium, false, CGSize(width: 98, height: 48)),
        (.medium, true, CGSize(width: 126, height: 48)),
        (.large, false, CGSize(width: 113, height: 56)),
        (.large, true, CGSize(width: 145, height: 56)),
    ])
    func hasTheSizeOfTheLibrary(size: LumioButton.Size, isLoading: Bool, expected: CGSize) {
        let button = LumioButton("Tombol", size: size, isLoading: isLoading) {}
        let actual = fittingSize(of: button)
        #expect(abs(actual.width - expected.width) < 1)
        #expect(actual.height == expected.height)
    }

    @Test(arguments: LumioButton.Size.allCases)
    func aShortLabelKeepsTheMinimumWidth(size: LumioButton.Size) {
        #expect(fittingSize(of: LumioButton("A", size: size) {}).width == 64)
    }

    @Test
    func aSpinnerTakesThePlaceOfTheIcons() {
        let icon = Image(systemName: "square")
        let withIcons = LumioButton("Tombol", leadingIcon: icon, trailingIcon: icon) {}
        let loading = LumioButton("Tombol", isLoading: true, leadingIcon: icon, trailingIcon: icon)
        {}
        #expect(fittingSize(of: loading).width < fittingSize(of: withIcons).width)
        #expect(
            fittingSize(of: loading) == fittingSize(of: LumioButton("Tombol", isLoading: true) {}))
    }

    @Test
    func fillsTheWidthOnlyWhenAsked() {
        let phone = CGSize(width: 370, height: 800)
        #expect(fittingSize(of: LumioButton("Tombol", fillsWidth: true) {}, in: phone).width == 370)
        #expect(fittingSize(of: LumioButton("Tombol") {}, in: phone).width < 100)
    }

    @Test(arguments: LumioButton.Size.allCases)
    func aLongLabelWrapsAndIsNotCutOffAtTheLargestTextSize(size: LumioButton.Size) {
        let button = LumioButton("Simpan dan cetak struk", size: size) {}
            .dynamicTypeSize(.accessibility5)
        let oneLine = fittingSize(of: button)
        let narrow = fittingSize(of: button, in: CGSize(width: 370, height: 2000))
        #expect(narrow.width <= 370)
        #expect(narrow.height > 1.8 * oneLine.height)
        // A label that does not fit the height would end in an ellipsis.
        #expect(fittingSize(of: button, in: CGSize(width: 370, height: 56)) == narrow)
    }
}
