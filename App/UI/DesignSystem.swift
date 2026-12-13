import SwiftUI

enum OrbitTheme {
    static let page = Color("Page")
    static let surface = Color("Surface")
    static let ink = Color("Ink")
    static let secondary = Color("Secondary")
    static let accent = Color("AccentColor")
    static let actionFill = Color("ActionFill")
    static let line = Color("Line")
    static let console = Color(red: 0.075, green: 0.09, blue: 0.085)
    static let consoleText = Color(red: 0.97, green: 0.96, blue: 0.92)
}

struct Eyebrow: View {
    let text: String
    var body: some View { Text(text.uppercased()).font(.caption.weight(.semibold)).tracking(1.6).foregroundStyle(OrbitTheme.secondary) }
}

struct OrbitPrimaryStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(Color.white)
            .background(enabled ? OrbitTheme.actionFill : OrbitTheme.secondary, in: RoundedRectangle(cornerRadius: 18))
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
            .animation(reduceMotion ? nil : .spring(response: 0.25, dampingFraction: 1), value: configuration.isPressed)
    }
}

struct Panel<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        content.padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .background(OrbitTheme.surface, in: RoundedRectangle(cornerRadius: 26))
            .overlay(RoundedRectangle(cornerRadius: 26).stroke(OrbitTheme.line, lineWidth: 1))
    }
}

struct StatusPill: View {
    let title: String
    var symbol = "circle.dotted"
    var body: some View {
        Label(title, systemImage: symbol).font(.caption.weight(.medium)).padding(.horizontal, 12).padding(.vertical, 8)
            .background(OrbitTheme.surface, in: Capsule())
            .overlay(Capsule().stroke(OrbitTheme.line, lineWidth: 1))
            .accessibilityElement(children: .combine)
    }
}

struct OrbitGlyph: View {
    var body: some View {
        ZStack {
            Circle().stroke(OrbitTheme.ink, lineWidth: 1.5).frame(width: 25, height: 25)
            Ellipse().stroke(OrbitTheme.ink, lineWidth: 1.5).frame(width: 36, height: 12).rotationEffect(.degrees(-35))
            Circle().fill(OrbitTheme.accent).frame(width: 7, height: 7).offset(x: 14, y: -8)
        }.frame(width: 40, height: 40).accessibilityHidden(true)
    }
}
