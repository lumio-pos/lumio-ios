// The values and names of `LumioTokens.kt` in lumio-android, from its `figma-export.json` of 2026-12-24.
// Change them there first, then here.

import SwiftUI

/// Primitive colors. Private, so that product code cannot use them.
private enum LumioPalette {
    static let orange50 = Color(argb: 0xFFFF_F5EC)
    static let orange100 = Color(argb: 0xFFFE_E8D7)
    static let orange200 = Color(argb: 0xFFFE_D1AB)
    static let orange300 = Color(argb: 0xFFFE_B575)
    static let orange400 = Color(argb: 0xFFFE_A755)
    static let orange500 = Color(argb: 0xFFFF_9305)
    static let orange600 = Color(argb: 0xFFC9_6800)
    static let orange700 = Color(argb: 0xFFA3_5404)
    static let orange800 = Color(argb: 0xFF7A_3D02)
    static let orange900 = Color(argb: 0xFF54_2801)
    static let neutral0 = Color(argb: 0xFFFF_FFFF)
    static let neutral50 = Color(argb: 0xFFFD_F9F6)
    static let neutral100 = Color(argb: 0xFFF7_F3EF)
    static let neutral200 = Color(argb: 0xFFE9_E5E2)
    static let neutral300 = Color(argb: 0xFFD7_D3D0)
    static let neutral400 = Color(argb: 0xFFA7_A4A1)
    static let neutral500 = Color(argb: 0xFF83_7F7D)
    static let neutral600 = Color(argb: 0xFF66_6260)
    static let neutral700 = Color(argb: 0xFF4A_4744)
    static let neutral800 = Color(argb: 0xFF30_2D2B)
    static let neutral900 = Color(argb: 0xFF1D_1A18)
    /// neutral/900 at 50% opacity.
    static let neutral900A50 = Color(argb: 0x801D_1A18)
    static let green50 = Color(argb: 0xFFE4_F8E7)
    static let green700 = Color(argb: 0xFF05_7836)
    static let red50 = Color(argb: 0xFFFE_EEEB)
    static let red600 = Color(argb: 0xFFB8_4D46)
    static let red700 = Color(argb: 0xFFA4_3B35)
    static let red800 = Color(argb: 0xFF8D_2522)
    static let yellow50 = Color(argb: 0xFFF8_F2DC)
    static let yellow300 = Color(argb: 0xFFED_C812)
    static let yellow700 = Color(argb: 0xFF76_6202)
}

/// Semantic colors. Each one is named for its role.
public enum LumioColors {
    /// App background (warm white).
    public static let bgApp = LumioPalette.neutral50
    /// Background for cards, panels, and dialogs.
    public static let bgSurface = LumioPalette.neutral0
    /// Muted background for secondary areas and photo placeholders.
    public static let bgSubtle = LumioPalette.neutral100
    /// Background for selected items. Pair with text/brand.
    public static let bgSelected = LumioPalette.orange50
    /// Dark background for Toast.
    public static let bgInverse = LumioPalette.neutral900
    /// Primary text and icons.
    public static let textPrimary = LumioPalette.neutral900
    /// Secondary text and icons, including input placeholders.
    public static let textSecondary = LumioPalette.neutral600
    /// Disabled text and icons.
    public static let textDisabled = LumioPalette.neutral400
    /// Text and icons on action/primary. Always dark, never white.
    public static let textOnPrimary = LumioPalette.neutral900
    /// Orange text, links, and icons on light backgrounds.
    public static let textBrand = LumioPalette.orange700
    /// Text and icons on action/danger.
    public static let textOnDanger = LumioPalette.neutral0
    /// Text and icons on dark backgrounds.
    public static let textOnInverse = LumioPalette.neutral0
    /// Dividers and card borders.
    public static let borderDefault = LumioPalette.neutral200
    /// Control borders: input fields and secondary buttons.
    public static let borderControl = LumioPalette.neutral500
    /// Keyboard focus ring.
    public static let borderFocus = LumioPalette.orange600
    /// Border for selected items.
    public static let borderSelected = LumioPalette.orange600
    /// Input field border in the error state.
    public static let borderError = LumioPalette.red700
    /// Primary button fill. One primary action per screen.
    public static let actionPrimary = LumioPalette.orange500
    /// Primary button fill on hover.
    public static let actionPrimaryHover = LumioPalette.orange400
    /// Primary button fill when pressed.
    public static let actionPrimaryPressed = LumioPalette.orange600
    /// Destructive button fill: delete, void, refund.
    public static let actionDanger = LumioPalette.red700
    /// Destructive button fill on hover.
    public static let actionDangerHover = LumioPalette.red600
    /// Destructive button fill when pressed.
    public static let actionDangerPressed = LumioPalette.red800
    /// Secondary and ghost button fill on hover.
    public static let actionNeutralHover = LumioPalette.neutral200
    /// Secondary and ghost button fill when pressed.
    public static let actionNeutralPressed = LumioPalette.neutral300
    /// Disabled button fill.
    public static let actionDisabled = LumioPalette.neutral200
    /// Success text and icons. Always with an icon.
    public static let statusSuccessFg = LumioPalette.green700
    /// Success background.
    public static let statusSuccessBg = LumioPalette.green50
    /// Error text and icons. Always with an icon.
    public static let statusErrorFg = LumioPalette.red700
    /// Error background.
    public static let statusErrorBg = LumioPalette.red50
    /// Warning text and line icons. Always with an icon.
    public static let statusWarningFg = LumioPalette.yellow700
    /// Warning background.
    public static let statusWarningBg = LumioPalette.yellow50
    /// Fill for a warning icon shape with a dark mark inside. Not for line icons or text.
    public static let statusWarningIcon = LumioPalette.yellow300
    /// Dark layer behind dialogs and sheets.
    public static let overlayScrim = LumioPalette.neutral900A50
}

/// Spacing on a 4 grid. The name equals the value.
public enum LumioSpace {
    public static let space0: CGFloat = 0
    public static let space2: CGFloat = 2
    public static let space4: CGFloat = 4
    public static let space8: CGFloat = 8
    public static let space12: CGFloat = 12
    public static let space16: CGFloat = 16
    public static let space20: CGFloat = 20
    public static let space24: CGFloat = 24
    public static let space32: CGFloat = 32
    public static let space40: CGFloat = 40
    public static let space48: CGFloat = 48
    public static let space64: CGFloat = 64
}

/// Corner radius. Inner radius = outer radius minus padding.
public enum LumioRadius {
    /// Small elements inside controls: badges, thumbnails.
    public static let radius8: CGFloat = 8
    /// Buttons and input fields.
    public static let radius12: CGFloat = 12
    /// Cards and tiles.
    public static let radius16: CGFloat = 16
    /// Dialogs and sheets.
    public static let radius24: CGFloat = 24
    /// Pill shape: chips, round badges.
    public static let radiusFull: CGFloat = 999
}

/// Control heights and icon sizes.
public enum LumioSize {
    public static let control40: CGFloat = 40
    public static let control48: CGFloat = 48
    public static let control56: CGFloat = 56
    public static let icon16: CGFloat = 16
    public static let icon20: CGFloat = 20
    public static let icon24: CGFloat = 24
}

/// Text styles in Plus Jakarta Sans. `relativeTo` is the iOS style that the page "iOS rules" of the Figma file iOS-Lumio names.
public enum LumioTypography {
    /// Amount due and change.
    public static let display = LumioTextStyle(
        font: .bold, size: 40, lineHeight: 48, relativeTo: .largeTitle)
    /// Summary figures on dashboards.
    public static let headline = LumioTextStyle(
        font: .bold, size: 28, lineHeight: 36, relativeTo: .title)
    /// Screen titles.
    public static let titleL = LumioTextStyle(
        font: .semiBold, size: 22, lineHeight: 28, relativeTo: .title2)
    /// Card and dialog titles, subtotals.
    public static let titleM = LumioTextStyle(
        font: .semiBold, size: 18, lineHeight: 24, relativeTo: .headline)
    /// List item titles and amounts on phone screens.
    public static let titleS = LumioTextStyle(
        font: .semiBold, size: 14, lineHeight: 20, relativeTo: .subheadline)
    /// Body text and product names.
    public static let bodyL = LumioTextStyle(
        font: .regular, size: 16, lineHeight: 24, relativeTo: .body)
    /// Secondary text.
    public static let bodyM = LumioTextStyle(
        font: .regular, size: 14, lineHeight: 20, relativeTo: .subheadline)
    /// Button labels.
    public static let label = LumioTextStyle(
        font: .semiBold, size: 16, lineHeight: 20, relativeTo: .headline)
    /// Badges and small captions.
    public static let caption = LumioTextStyle(
        font: .semiBold, size: 12, lineHeight: 16, relativeTo: .footnote)
}

/// Elevation levels. Flat has no shadow and uses `LumioColors.borderDefault` instead.
public enum LumioElevation {
    /// For things that float briefly: Toast and menus.
    public static let raised = [
        LumioShadow(color: Color(argb: 0x1F1D_1A18), blur: 12, x: 0, y: 4),
        LumioShadow(color: Color(argb: 0x141D_1A18), blur: 2, x: 0, y: 1),
    ]
    /// For things that cover the screen: dialogs and sheets, over a scrim.
    public static let overlay = [
        LumioShadow(color: Color(argb: 0x331D_1A18), blur: 40, x: 0, y: 16),
        LumioShadow(color: Color(argb: 0x141D_1A18), blur: 8, x: 0, y: 4),
    ]
}
