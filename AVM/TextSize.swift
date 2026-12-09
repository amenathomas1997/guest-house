// TextSize.swift
// Guest House — accessible virtual machines
//
// A text size of Guest House's own (2026-12-09, WCAG audit F10, criteria
// 1.4.4 and 1.4.8). macOS has no Dynamic Type for Mac apps: SwiftUI's
// dynamicTypeSize changes nothing here (measured that day: body text is
// 16 points high at every setting), so the fonts are scaled by hand. At
// 100 percent every font is the system's own, exactly as before.

import AppKit
import SwiftUI

enum TextSize {
    static let key = "TextSizePercent"
    static let choices = [100, 115, 130, 150, 175, 200]

    static var percent: Int {
        let stored = UserDefaults.standard.integer(forKey: key)
        return choices.contains(stored) ? stored : 100
    }

    static var scale: CGFloat { CGFloat(percent) / 100 }

    /// The system's font for a text style, larger by the chosen percent.
    static func font(_ style: Font.TextStyle) -> Font {
        guard percent != 100 else { return .system(style) }
        let size = (NSFont.preferredFont(forTextStyle: appKitStyle(style)).pointSize * scale).rounded()
        return .system(size: size, weight: style == .headline ? .bold : .regular)
    }

    /// The same for AppKit's own views (the machine table, alerts' fields).
    static func nsFont(_ style: NSFont.TextStyle = .body, bold: Bool = false) -> NSFont {
        let size = (NSFont.preferredFont(forTextStyle: style).pointSize * scale).rounded()
        return bold ? .boldSystemFont(ofSize: size) : .systemFont(ofSize: size)
    }

    private static func appKitStyle(_ style: Font.TextStyle) -> NSFont.TextStyle {
        switch style {
        case .largeTitle: return .largeTitle
        case .title: return .title1
        case .title2: return .title2
        case .title3: return .title3
        case .headline: return .headline
        case .subheadline: return .subheadline
        case .callout: return .callout
        case .footnote: return .footnote
        case .caption: return .caption1
        case .caption2: return .caption2
        default: return .body
        }
    }
}

/// On the root of each window: plain text and control titles with no font
/// of their own follow the setting, at once when it changes.
private struct TextSizeRoot: ViewModifier {
    @AppStorage(TextSize.key) private var percent = 100

    func body(content: Content) -> some View {
        // nil at 100: the system's own font, and no change of the view's
        // identity (its state) when the setting moves.
        content.font(percent == 100 ? nil : TextSize.font(.body))
    }
}

extension View {
    func textSizeRoot() -> some View { modifier(TextSizeRoot()) }
}
