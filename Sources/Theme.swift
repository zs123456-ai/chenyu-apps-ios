import SwiftUI

enum Brand {
    static let paper = Color(red: 0.953, green: 0.937, blue: 0.902)
    static let paper2 = Color(red: 0.918, green: 0.894, blue: 0.843)
    static let card = Color(red: 0.988, green: 0.980, blue: 0.961)
    static let ink = Color(red: 0.086, green: 0.075, blue: 0.059)
    static let ink2 = Color(red: 0.290, green: 0.267, blue: 0.235)
    static let muted = Color(red: 0.471, green: 0.439, blue: 0.392)
    static let rule = Color(red: 0.871, green: 0.839, blue: 0.776)
    static let accent = Color(red: 0.749, green: 0.231, blue: 0.133)
    static let dark = Color(red: 0.114, green: 0.102, blue: 0.086)
    static let darkCard = Color(red: 0.141, green: 0.125, blue: 0.098)
    static let darkMuted = Color(red: 0.651, green: 0.616, blue: 0.561)
}

extension Font {
    static func serif(_ size: CGFloat) -> Font {
        .system(size: size, design: .serif)
    }

    static func mono(_ size: CGFloat) -> Font {
        .system(size: size, design: .monospaced)
    }
}

func money(_ value: Double, decimals: Bool = true) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .decimal
    formatter.groupingSeparator = ","
    formatter.minimumFractionDigits = decimals ? 2 : 0
    formatter.maximumFractionDigits = decimals ? 2 : 0
    let text = formatter.string(from: NSNumber(value: abs(value))) ?? "0"
    return (value < 0 ? "−¥" : "¥") + text
}

struct SectionLabel: View {
    private let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.mono(10.5))
            .tracking(1.4)
            .foregroundStyle(Brand.muted)
    }
}

struct CardBox<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Brand.card)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Brand.rule, lineWidth: 1)
            )
    }
}

struct ChipButton: View {
    let title: String
    var isOn: Bool = false
    var dot: Color? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                if let dot {
                    Circle()
                        .fill(dot)
                        .frame(width: 7, height: 7)
                }
                Text(title)
                    .font(.system(size: 13.5))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .foregroundStyle(isOn ? Brand.paper : Brand.ink2)
            .background(
                Capsule().fill(isOn ? Brand.ink : Color.clear)
            )
            .overlay(
                Capsule().stroke(isOn ? Brand.ink : Brand.rule, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

struct RoundButton: View {
    let title: String
    var filled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15))
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .foregroundStyle(filled ? Brand.paper : Brand.ink)
                .background(
                    Capsule().fill(filled ? Brand.ink : Color.clear)
                )
                .overlay(
                    Capsule().stroke(filled ? Brand.ink : Brand.rule, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

struct FieldBox<Content: View>: View {
    let label: String
    private let content: Content

    init(_ label: String, @ViewBuilder content: () -> Content) {
        self.label = label
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.mono(10.5))
                .tracking(1.2)
                .foregroundStyle(Brand.muted)

            content
                .padding(.horizontal, 14)
                .frame(height: 46)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Brand.paper)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Brand.rule, lineWidth: 1)
                )
        }
    }
}
