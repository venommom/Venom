import SwiftUI
import UIKit

enum AType {
    static let displayLarge = Font.system(size: 34, weight: .heavy)
    static let headlineMedium = Font.system(size: 22, weight: .bold)
    static let titleLarge = Font.system(size: 20, weight: .bold)
    static let titleMedium = Font.system(size: 16, weight: .semibold)
    static let titleSmall = Font.system(size: 14, weight: .semibold)
    static let bodyLarge = Font.system(size: 16)
    static let bodyMedium = Font.system(size: 14)
    static let bodySmall = Font.system(size: 12)
    static let labelLarge = Font.system(size: 14, weight: .semibold)
    static let labelMedium = Font.system(size: 12, weight: .semibold)
    static let mono = Font.system(size: 10.5, weight: .medium, design: .monospaced)
    static let monoSmall = Font.system(size: 9.5, weight: .semibold, design: .monospaced)
}

enum APalette {
    static let accent = Color(red: 0xF4 / 255.0, green: 0xE3 / 255.0, blue: 0xC1 / 255.0)
}

enum AMetric {
    static let gutter: CGFloat = 16
    static let shelfCard: CGFloat = 150
    static let gridGap: CGFloat = 12
    static let shelfGap: CGFloat = 14
    static let rowArt: CGFloat = 52
    static let cardCorner: CGFloat = 12
}

struct ADots: View {
    var color: Color = .white

    var body: some View {
        Canvas { context, size in
            let step: CGFloat = 13
            let radius: CGFloat = 0.9
            var y: CGFloat = step / 2
            while y < size.height {
                var x: CGFloat = step / 2
                while x < size.width {
                    let rect = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
                    context.fill(Path(ellipseIn: rect), with: .color(color.opacity(0.05)))
                    x += step
                }
                y += step
            }
        }
        .allowsHitTesting(false)
    }
}

struct AActionArt: View {
    let icon: String
    var accent: Color = APalette.accent
    var logo: String? = nil

    var body: some View {
        ZStack {
            VenomPalette.surfaceVariant
            RadialGradient(
                colors: [accent.opacity(0.20), .clear],
                center: UnitPoint(x: 0.15, y: 1.05),
                startRadius: 0,
                endRadius: 140
            )
            ADots()
            if let logo {
                Text(logo)
                    .font(.system(size: 30, weight: .bold))
                    .foregroundColor(accent)
            } else {
                Image(systemName: icon)
                    .font(.system(size: 38, weight: .regular))
                    .foregroundColor(accent)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: AMetric.cardCorner, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AMetric.cardCorner, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
        )
    }
}

struct AActionCard: View {
    let icon: String
    let label: String
    let subtitle: String
    var accent: Color = APalette.accent
    var logo: String? = nil
    var width: CGFloat = AMetric.shelfCard
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                AActionArt(icon: icon, accent: accent, logo: logo)
                Text(label)
                    .font(AType.titleMedium)
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .padding(.top, 10)
                Text(subtitle)
                    .font(AType.bodyMedium)
                    .foregroundColor(VenomPalette.onSurfaceVariant)
                    .lineLimit(1)
            }
            .frame(width: width, alignment: .leading)
        }
        .buttonStyle(PressScaleButtonStyle())
    }
}

struct AShelfCard: View {
    let title: String
    let subtitle: String
    var thumb: URL? = nil
    var pinned: Bool = false
    var width: CGFloat = AMetric.shelfCard
    var corner: CGFloat = AMetric.cardCorner
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                ZStack {
                    VenomPalette.surfaceVariant
                    if let thumb {
                        AsyncImage(url: thumb) { phase in
                            if let image = phase.image {
                                image.resizable().scaledToFill()
                            } else {
                                Color.clear
                            }
                        }
                    }
                }
                .frame(width: width, height: width)
                .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: corner, style: .continuous)
                        .stroke(Color.white.opacity(0.07), lineWidth: 0.5)
                )

                HStack(spacing: 4) {
                    if pinned {
                        Image(systemName: "pin.fill")
                            .font(.system(size: 11))
                            .foregroundColor(VenomPalette.onSurfaceVariant)
                    }
                    Text(title)
                        .font(AType.titleMedium)
                        .foregroundColor(.white)
                        .lineLimit(1)
                }
                .padding(.top, 10)

                Text(subtitle)
                    .font(AType.bodyMedium)
                    .foregroundColor(VenomPalette.onSurfaceVariant)
                    .lineLimit(1)
            }
            .frame(width: width, alignment: .leading)
        }
        .buttonStyle(PressScaleButtonStyle())
    }
}

struct ASectionHeader: View {
    let title: String
    var subtitle: String = ""
    var onShowAll: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(AType.titleLarge)
                    .foregroundColor(.white)
                    .lineLimit(2)
                if !subtitle.isEmpty {
                    Text(subtitle)
                        .font(AType.bodyMedium)
                        .foregroundColor(VenomPalette.onSurfaceVariant)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
            if let onShowAll {
                Button(action: onShowAll) {
                    HStack(spacing: 2) {
                        Text("Show all")
                            .font(AType.labelLarge)
                            .foregroundColor(.white)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(VenomPalette.onSurfaceVariant)
                    }
                    .padding(.leading, 12)
                    .padding(.trailing, 6)
                    .padding(.vertical, 6)
                    .background(VenomPalette.surfaceVariant)
                    .clipShape(Capsule())
                }
                .buttonStyle(PressScaleButtonStyle())
            }
        }
        .padding(.horizontal, AMetric.gutter)
        .padding(.vertical, 10)
    }
}

struct AShelfScroll<Content: View>: View {
    var spacing: CGFloat = AMetric.shelfGap
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: spacing) {
                content
            }
            .padding(.horizontal, AMetric.gutter)
        }
    }
}

struct ALinkItem: Identifiable {
    let id: String
    let icon: String
    let title: String
    let subtitle: String
    let tint: Color
}

struct ALibraryLinks: View {
    let items: [ALinkItem]
    var fullWidth: ALinkItem? = nil
    let onTap: (ALinkItem) -> Void

    private let tints: [Color] = [
        Color(red: 0x7C / 255.0, green: 0x9C / 255.0, blue: 0xFF / 255.0),
        Color(red: 0x5F / 255.0, green: 0xD4 / 255.0, blue: 0xA6 / 255.0),
        Color(red: 0xFF / 255.0, green: 0xB8 / 255.0, blue: 0x6B / 255.0),
        Color(red: 0xFF / 255.0, green: 0x8F / 255.0, blue: 0xB1 / 255.0),
        Color(red: 0xB7 / 255.0, green: 0x9C / 255.0, blue: 0xFF / 255.0),
        Color(red: 0x6F / 255.0, green: 0xD3 / 255.0, blue: 0xF2 / 255.0)
    ]

    private func rows() -> [[ALinkItem]] {
        stride(from: 0, to: items.count, by: 2).map { start in
            Array(items[start..<min(start + 2, items.count)])
        }
    }

    var body: some View {
        VStack(spacing: 10) {
            ForEach(Array(rows().enumerated()), id: \.offset) { rowIndex, row in
                HStack(spacing: 10) {
                    ForEach(Array(row.enumerated()), id: \.element.id) { column, item in
                        card(item, tint: tints[(rowIndex * 2 + column) % tints.count], full: false)
                    }
                    if row.count == 1 {
                        Color.clear.frame(maxWidth: .infinity)
                    }
                }
            }
            if let fullWidth {
                card(fullWidth, tint: Color(red: 0x1E / 255.0, green: 0xD7 / 255.0, blue: 0x64 / 255.0), full: true)
            }
        }
        .padding(.horizontal, AMetric.gutter)
    }

    private func card(_ item: ALinkItem, tint: Color, full: Bool) -> some View {
        Button { onTap(item) } label: {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(tint.opacity(0.26))
                    .frame(width: 40, height: 40)
                    .overlay(
                        Image(systemName: item.icon)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(tint)
                    )
                VStack(alignment: .leading, spacing: 1) {
                    Text(item.title)
                        .font(AType.titleSmall)
                        .foregroundColor(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text(item.subtitle)
                        .font(AType.bodySmall)
                        .foregroundColor(VenomPalette.onSurfaceVariant)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
            .background(
                LinearGradient(
                    colors: [tint.opacity(0.18), tint.opacity(0.05)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .background(VenomPalette.surfaceVariant)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(tint.opacity(0.28), lineWidth: 0.5)
            )
        }
        .buttonStyle(PressScaleButtonStyle())
    }
}

struct APageHeader: View {
    let title: String
    var subtitle: String? = nil
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 38, height: 38)
                    .background(VenomPalette.surfaceVariant)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            Text(title)
                .font(AType.displayLarge)
                .tracking(-0.5)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(AType.bodyMedium)
                    .foregroundColor(VenomPalette.onSurfaceVariant)
            }
        }
        .padding(.horizontal, AMetric.gutter)
        .padding(.top, 8)
    }
}

struct AMessageState: View {
    let message: String
    var actionLabel: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 16) {
            Text(message)
                .font(AType.bodyLarge)
                .foregroundColor(VenomPalette.onSurfaceVariant)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if let actionLabel, let action {
                Button(action: action) {
                    Text(actionLabel)
                        .font(AType.labelLarge)
                        .foregroundColor(.black)
                        .padding(.horizontal, 24)
                        .frame(height: 40)
                        .background(APalette.accent)
                        .clipShape(Capsule())
                }
                .buttonStyle(PressScaleButtonStyle())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, AMetric.gutter + 6)
        .padding(.vertical, 48)
    }
}

struct APill: View {
    let title: String
    var selected: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(selected ? AType.labelLarge : AType.labelMedium)
                .foregroundColor(selected ? .white : .white.opacity(0.66))
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .frame(height: 32)
                .background(Capsule().fill(selected ? Color.white.opacity(0.18) : Color.clear))
        }
        .buttonStyle(.plain)
    }
}

extension Array {
    func achunked(_ size: Int) -> [[Element]] {
        guard size > 0 else { return [] }
        return stride(from: 0, to: count, by: size).map { Array(self[$0..<Swift.min($0 + size, count)]) }
    }
}
