import LumioDesignSystem
import SwiftUI
import Testing

struct LumioColorsTests {
    @Test
    func readsRedGreenAndBlue() {
        let color = LumioColors.actionPrimary.resolve(in: EnvironmentValues())
        #expect(
            color == Color.Resolved(colorSpace: .sRGB, red: 1, green: 0x93 / 255, blue: 0x05 / 255))
    }

    @Test
    func readsTheOpacity() {
        let scrim = LumioColors.overlayScrim.resolve(in: EnvironmentValues())
        #expect(abs(scrim.opacity - 0x80 / 255) < 0.001)
    }
}
