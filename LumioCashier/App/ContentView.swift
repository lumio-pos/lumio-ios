import LumioDesignSystem
import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("Lumio Kasir")
            .lumioTextStyle(LumioTypography.headline)
            .foregroundStyle(LumioColors.textPrimary)
            .padding(LumioSpace.space16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(LumioColors.bgApp)
    }
}

#Preview {
    ContentView()
}
