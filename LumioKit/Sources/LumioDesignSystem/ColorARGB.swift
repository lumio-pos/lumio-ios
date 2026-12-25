import SwiftUI

extension Color {
    /// The notation of `LumioTokens.kt`: alpha, red, green and blue, with two hexadecimal digits each.
    init(argb: UInt32) {
        func channel(_ shift: UInt32) -> Double { Double((argb >> shift) & 0xFF) / 255 }
        self.init(
            .sRGB, red: channel(16), green: channel(8), blue: channel(0), opacity: channel(24))
    }
}
