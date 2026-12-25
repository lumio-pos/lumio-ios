import SwiftUI

/// One shadow of an elevation level.
public struct LumioShadow: Sendable {
    public let color: Color
    /// The blur as Figma and Android count it. SwiftUI takes half of it as the `radius` of a shadow.
    public let blur: CGFloat
    public let x: CGFloat
    public let y: CGFloat
}
