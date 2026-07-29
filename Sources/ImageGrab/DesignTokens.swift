import AppKit
import SwiftUI

/// The complete visual vocabulary for ImageGrab. Views compose these values
/// instead of inventing local colours, spacing, radii, type, or elevation.
enum DesignTokens {
    enum Colors {
        static let surface0NS = NSColor(
            calibratedRed: 20.0 / 255.0,
            green: 20.0 / 255.0,
            blue: 22.0 / 255.0,
            alpha: 1
        )
        static let surface1NS = NSColor(
            calibratedRed: 28.0 / 255.0,
            green: 28.0 / 255.0,
            blue: 30.0 / 255.0,
            alpha: 1
        )
        static let capsuleFillNS = surface1NS.withAlphaComponent(0.92)
        static let surface2NS = NSColor.white.withAlphaComponent(0.08)
        static let surface2HoverNS = NSColor.white.withAlphaComponent(0.12)
        static let hairlineNS = NSColor.white.withAlphaComponent(0.12)
        static let swatchInnerStrokeNS = NSColor.white.withAlphaComponent(0.25)
        static let accentNS = NSColor(
            calibratedRed: 94.0 / 255.0,
            green: 158.0 / 255.0,
            blue: 255.0 / 255.0,
            alpha: 1
        )
        static let accentPressedNS = accentNS.withAlphaComponent(0.82)
        static let scrimNS = NSColor.black.withAlphaComponent(0.45)
        static let shadowNS = NSColor.black.withAlphaComponent(0.40)
        static let glassButtonNS = NSColor.black.withAlphaComponent(0.56)
        static let glassButtonHoverNS = NSColor.black.withAlphaComponent(0.72)
        static let destructiveNS = NSColor.systemRed
        static let labelNS = NSColor.labelColor
        static let secondaryLabelNS = NSColor.secondaryLabelColor
        static let clearNS = NSColor.clear
        static let defaultAnnotationNS = NSColor.systemRed
        static let defaultTextBackgroundNS = NSColor.white

        static let surface0 = SwiftUI.Color(nsColor: surface0NS)
        static let surface1 = SwiftUI.Color(nsColor: surface1NS)
        static let surface2 = SwiftUI.Color(nsColor: surface2NS)
        static let surface2Hover = SwiftUI.Color(nsColor: surface2HoverNS)
        static let hairline = SwiftUI.Color(nsColor: hairlineNS)
        static let accent = SwiftUI.Color(nsColor: accentNS)
        static let scrim = SwiftUI.Color(nsColor: scrimNS)
        static let shadow = SwiftUI.Color(nsColor: shadowNS)
        static let glassButton = SwiftUI.Color(nsColor: glassButtonNS)
        static let glassButtonHover = SwiftUI.Color(nsColor: glassButtonHoverNS)
        static let destructive = SwiftUI.Color(nsColor: destructiveNS)
        static let label = SwiftUI.Color(nsColor: labelNS)
        static let secondaryLabel = SwiftUI.Color(nsColor: secondaryLabelNS)
        static let clear = SwiftUI.Color.clear

        static let annotationPaletteNS: [NSColor] = [
            NSColor(calibratedRed: 1, green: 95.0 / 255.0, blue: 87.0 / 255.0, alpha: 1),
            NSColor(calibratedRed: 1, green: 179.0 / 255.0, blue: 64.0 / 255.0, alpha: 1),
            NSColor(calibratedRed: 52.0 / 255.0, green: 199.0 / 255.0, blue: 89.0 / 255.0, alpha: 1),
            accentNS,
            .white,
            .black
        ]
    }

    enum Radius {
        static let thumbnail: CGFloat = 6
        static let card: CGFloat = 8
        static let panel: CGFloat = 10
        static let pill: CGFloat = 999

        static func pillFor(_ bounds: CGRect) -> CGFloat {
            max(.zero, min(bounds.width, bounds.height) / 2)
        }
    }

    enum Spacing {
        static let xSmall: CGFloat = 4
        static let small: CGFloat = 8
        static let medium: CGFloat = 12
        static let large: CGFloat = 16
        static let xLarge: CGFloat = 20
        static let xxLarge: CGFloat = 24
    }

    enum Typography {
        @MainActor static let titleNS = NSFont.systemFont(ofSize: 13, weight: .semibold)
        @MainActor static let bodyNS = NSFont.systemFont(ofSize: 13, weight: .regular)
        @MainActor static let labelNS = NSFont.systemFont(ofSize: 11, weight: .regular)
        @MainActor static let labelMediumNS = NSFont.systemFont(ofSize: 11, weight: .medium)
        @MainActor static let monoNS = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)

        static let title = Font.system(size: 13, weight: .semibold)
        static let body = Font.system(size: 13, weight: .regular)
        static let label = Font.system(size: 11, weight: .regular)
        static let labelMedium = Font.system(size: 11, weight: .medium)
        static let mono = Font.system(size: 11, design: .monospaced)
        static let icon = Font.system(size: 14, weight: .medium)
    }

    enum Elevation {
        static let opacity: Float = 0.40
        static let y: CGFloat = 8
        static let blur: CGFloat = 24
    }

    enum Size {
        static let hairline: CGFloat = 1
        static let selectionRing: CGFloat = 2
        static let selectionRingOffset: CGFloat = 2
        static let iconButton: CGFloat = 28
        static let iconPoint: CGFloat = 14
        static let glassButton: CGFloat = 24
        static let swatch: CGFloat = 18
        static let swatchSlot: CGFloat = 26
        static let pickerGlyph: CGFloat = 16
        static let pickerGlyphPoint: CGFloat = 12
        static let pickerGlyphGap: CGFloat = 4
        static let dividerLength: CGFloat = 24
        static let dividerWidth: CGFloat = 1
        static let toolbarHeight: CGFloat = 40
        static let toolbarAreaHeight: CGFloat = 76
        static let capsulePadding: CGFloat = 6
        static let toolbarGap: CGFloat = 2
        static let toolbarDividerInset: CGFloat = 2
        static let settingsPopoverWidth: CGFloat = 290
        static let settingsPopoverHeight: CGFloat = 44
        static let settingsLabelWidth: CGFloat = 36
        static let settingsValueWidth: CGFloat = 48
        static let settingsLabelHeight: CGFloat = 16
        static let settingsCompactLabelHeight: CGFloat = 14
        static let settingsControlHeight: CGFloat = 24
        static let settingsCompactControlHeight: CGFloat = 18
        static let settingsLabelY: CGFloat = 14
        static let settingsControlY: CGFloat = 10
        static let settingsUpperLabelY: CGFloat = 15
        static let settingsUpperControlY: CGFloat = 12
        static let settingsSliderX: CGFloat = 52
        static let settingsWideSliderWidth: CGFloat = 170
        static let settingsWideValueX: CGFloat = 230
        static let settingsCompactSliderWidth: CGFloat = 60
        static let settingsCompactValueX: CGFloat = 112
        static let settingsSecondColumnX: CGFloat = 156
        static let settingsSecondSliderX: CGFloat = 192
        static let settingsSecondValueX: CGFloat = 244
        static let toastHeight: CGFloat = 28
        static let toastWidth: CGFloat = 240
        static let toastY: CGFloat = 46
        static let bottomBarHeight: CGFloat = 56
        static let previewScreenFraction: CGFloat = 0.8
        static let minimumPreviewWidth: CGFloat = 1080
        static let minimumActionWidth: CGFloat = 88
        static let primaryActionWidth: CGFloat = 136
        static let previewUtilityWidth: CGFloat = 96
        static let metadataWidth: CGFloat = 132
        static let metadataBaselineInset: CGFloat = 1
        static let filenameMinimumWidth: CGFloat = 120
        static let filenameHeight: CGFloat = 28
        static let popoverWidth: CGFloat = 320
        static let popoverHeight: CGFloat = 400
        static let popoverHeaderHeight: CGFloat = 44
        static let popoverFooterHeight: CGFloat = 40
        static let popoverGridCardWidth: CGFloat = 140
        static let panelGridCardWidth: CGFloat = 288
        static let gridCardHeight: CGFloat = 96
        static let stripHeight: CGFloat = 148
        static let stripInitialWidth: CGFloat = 1000
        static let stripHintWidth: CGFloat = 184
        static let stripCardWidth: CGFloat = 160
        static let stripCardHeight: CGFloat = 96
        static let renameFieldHeight: CGFloat = 24
        static let quickViewInset: CGFloat = 16
        static let quickViewScreenFraction: CGFloat = 0.60
        static let quickViewAccessoryWidth: CGFloat = 36
        static let quickViewAccessoryHeight: CGFloat = 28
    }

    enum Motion {
        static let hoverFade: TimeInterval = 0.12
        static let toastHold: TimeInterval = 1.5
        static let toastFade: TimeInterval = 0.15
        static let copyFeedback: TimeInterval = 1.0
        static let stripPresent: TimeInterval = 0.18
        static let stripDismiss: TimeInterval = 0.15
        static let dragLiftScale: CGFloat = 1.04
        static let restingScale: CGFloat = 1
        static let dragLiftHold: TimeInterval = 0.6
    }

    enum Behavior {
        static let clearAllConfirmationThreshold = 5
        static let defaultToolIndex = 1
        static let escapeKeyCode: UInt16 = 53
        static let blurMinimum = 2.0
        static let blurMaximum = 60.0
        static let arrowHeadMinimum = 6.0
        static let arrowHeadMaximum = 48.0
        static let arrowTailMinimum = 1.0
        static let arrowTailMaximum = 12.0
        static let arrowTailStepDenominator = 2.0
    }

    enum Opacity {
        static let full: CGFloat = 1
        static let disabled: CGFloat = 0.45
    }
}
