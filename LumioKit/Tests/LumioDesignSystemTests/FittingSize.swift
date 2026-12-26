import SwiftUI

/// The size a view takes in this space.
@MainActor
func fittingSize(
    of view: some View, in space: CGSize = CGSize(width: 2000, height: 2000)
) -> CGSize {
    UIHostingController(rootView: view).sizeThatFits(in: space)
}
