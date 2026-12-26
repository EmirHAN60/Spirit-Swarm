import SwiftUI

extension Color {
    static let night = Color(uiColor: Theme.night)
    static let cream = Color(uiColor: Theme.cream)
    static let softText = Color(uiColor: Theme.soft)
}

extension Font {
    /// The serif letters of iOS fit the old forest.
    static func forest(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font { .system(size: size, weight: weight, design: .serif) }
}

/// A solid button that sinks when it is pressed.
struct StoneButton: ButtonStyle {
    enum Look {
        case plain, main, chosen, essence, gems
    }

    var look = Look.plain
    var isWide = true
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.forest(look == .main ? 22 : 17))
            .multilineTextAlignment(.center)
            .foregroundStyle(ink)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: isWide ? .infinity : nil, minHeight: look == .main ? 58 : 48)
            .background {
                RoundedRectangle(cornerRadius: 12).fill(fill)
                    .background { RoundedRectangle(cornerRadius: 12).fill(Color.night).offset(y: configuration.isPressed ? 1 : 3) }
            }
            .offset(y: configuration.isPressed ? 2 : 0)
            .opacity(isEnabled ? 1 : 0.45)
            .contentShape(Rectangle())
    }

    private var fill: Color {
        switch look {
        case .plain: Color(uiColor: Theme.button)
        case .main: Color(uiColor: Theme.main)
        case .chosen: .cream
        case .essence: Color(uiColor: Theme.essenceButton)
        case .gems: Color(uiColor: Theme.gemsButton)
        }
    }

    private var ink: Color {
        switch look {
        case .main: Color(uiColor: Theme.mainText)
        case .chosen: .night
        default: .cream
        }
    }
}

/// The panel behind every menu.
struct Sheet<Content: View>: View {
    var isTall = false
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 10) { content }
            .padding(18)
            .frame(maxWidth: 400, maxHeight: isTall ? .infinity : nil, alignment: .top)
            .background {
                RoundedRectangle(cornerRadius: 20).fill(Color(uiColor: Theme.panel))
                    .overlay { RoundedRectangle(cornerRadius: 20).stroke(Color(uiColor: Theme.edge), lineWidth: 2) }
            }
            .foregroundStyle(Color.cream)
            .font(.forest(17))
    }
}

struct SheetTitle: View {
    let key: String
    init(_ key: String) { self.key = key }

    var body: some View {
        Text(L10n.text(key)).font(.forest(27, .bold)).multilineTextAlignment(.center).minimumScaleFactor(0.7).accessibilityAddTraits(.isHeader)
    }
}

/// "Back" on the left and the title in the middle.
struct SheetHeader: View {
    let title: String
    let back: () -> Void

    var body: some View {
        ZStack {
            HStack {
                Button(L10n.text("back"), action: back).buttonStyle(StoneButton(isWide: false))
                Spacer()
            }
            SheetTitle(title)
        }
    }
}

struct MoneyRow: View {
    let profile: Profile

    var body: some View {
        HStack {
            amount(profile.essence, "essence", Theme.essence)
            Spacer()
            amount(profile.gems, "gems", Theme.gems)
        }
    }

    private func amount(_ value: Int, _ key: String, _ color: UIColor) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(value.formatted()).font(.forest(21, .bold)).monospacedDigit()
            Text(L10n.text(key)).font(.forest(14))
        }
        .foregroundStyle(Color(uiColor: color))
        .accessibilityElement(children: .combine)
    }
}

struct StarRow: View {
    let count: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(1..<4, id: \.self) { index in
                Image(systemName: "star.fill").font(.system(size: 20))
                    .foregroundStyle(Color(uiColor: index <= count ? Theme.main : Theme.edge))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.text("stars", count))
    }
}
