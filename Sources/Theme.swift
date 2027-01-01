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

/// 玻璃需要背景有颜色可折射：纸色底 + 两块极淡的光晕
struct GlassBackdrop: View {
    var body: some View {
        ZStack {
            Brand.paper

            RadialGradient(
                colors: [Brand.accent.opacity(0.12), .clear],
                center: .topTrailing,
                startRadius: 20,
                endRadius: 460
            )

            RadialGradient(
                colors: [Color(red: 0.29, green: 0.42, blue: 0.34).opacity(0.10), .clear],
                center: .bottomLeading,
                startRadius: 20,
                endRadius: 420
            )
        }
        .ignoresSafeArea()
    }
}

struct SectionLabel: View {    private let text: String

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
            .background {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Brand.card.opacity(0.34))
                    )
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(0.66), lineWidth: 1)
            )
            .shadow(color: Brand.ink.opacity(0.09), radius: 16, x: 0, y: 9)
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
            .background {
                if isOn {
                    Capsule().fill(Brand.ink)
                } else {
                    Capsule()
                        .fill(.ultraThinMaterial)
                        .overlay(Capsule().fill(Brand.card.opacity(0.3)))
                }
            }
            .overlay(
                Capsule().stroke(isOn ? Brand.ink : Color.white.opacity(0.7), lineWidth: 1)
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
                .background {
                    if filled {
                        Capsule().fill(Brand.ink)
                    } else {
                        Capsule()
                            .fill(.ultraThinMaterial)
                            .overlay(Capsule().fill(Brand.card.opacity(0.32)))
                    }
                }
                .overlay(
                    Capsule().stroke(filled ? Color.white.opacity(0.16) : Color.white.opacity(0.72), lineWidth: 1)
                )
                .shadow(color: filled ? Brand.ink.opacity(0.18) : Brand.ink.opacity(0.06), radius: 10, x: 0, y: 6)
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
                .background {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Brand.paper.opacity(0.36))
                        )
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.white.opacity(0.7), lineWidth: 1)
                )
        }
    }
}
