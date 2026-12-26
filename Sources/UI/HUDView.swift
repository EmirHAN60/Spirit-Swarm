import SwiftUI

/// The numbers over a run. Only the pause button takes touches.
struct HUDView: View {
    @ObservedObject var hud: HUD
    @ObservedObject var model: GameModel

    private var isShown: Bool { model.screen == nil || model.screen == .pause || model.screen == .revive }
    private var tint: Color { Color(uiColor: Theme.tint(hud.values.form)) }

    var body: some View {
        if isShown {
            VStack(spacing: 0) {
                top
                track(Double(hud.values.way) / 100, color: .cream, height: 6).padding(.top, 8).accessibilityHidden(true)
                if let form = hud.values.form { FormLine(form: form).id(hud.shifts).padding(.top, 12) }
                Spacer()
                hint
                link.padding(.top, 12)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
        }
    }

    private var top: some View {
        HStack(alignment: .top) {
            Button { model.pause() } label: { Image(systemName: "pause.fill").font(.system(size: 20)).frame(width: 24, height: 32) }
                .buttonStyle(StoneButton(isWide: false))
                .accessibilityLabel(L10n.text("pause"))
            Spacer()
            VStack(spacing: 0) {
                Text("\(hud.values.count)").font(.forest(44, .bold)).monospacedDigit().foregroundStyle(tint)
                Text(formName).font(.forest(17)).foregroundStyle(Color.cream)
            }
            .shadow(color: .night, radius: 4)
            .allowsHitTesting(false)
            Spacer()
            Color.clear.frame(width: 48, height: 48).allowsHitTesting(false)
        }
    }

    private var formName: String {
        guard let form = hud.values.form else { return " " }
        return L10n.text("form.\(form.rawValue)") + " " + String(repeating: "I", count: hud.values.level)
    }

    private var hint: some View {
        ZStack {
            if let hint = hud.values.hint {
                Text(L10n.text("hint.\(hint.rawValue)"))
                    .font(.forest(18)).multilineTextAlignment(.center).foregroundStyle(Color.cream)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background { RoundedRectangle(cornerRadius: 14).fill(Color.night.opacity(0.78)) }
                    .frame(maxWidth: 330)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.25), value: hud.values.hint)
        .allowsHitTesting(false)
    }

    private var link: some View {
        VStack(spacing: 3) {
            Text(L10n.text("link")).font(.forest(15)).foregroundStyle(Color.cream).shadow(color: .night, radius: 3)
            track(Double(hud.values.energy) / 50, color: tint, height: 9)
                .shadow(color: hud.values.isLinked ? tint : .clear, radius: 7)
        }
        .frame(width: 210)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.text("link"))
        .accessibilityValue(Text(Double(hud.values.energy) / 50, format: .percent))
    }

    private func track(_ share: Double, color: Color, height: CGFloat) -> some View {
        GeometryReader { space in
            Capsule().fill(color).frame(width: space.size.width * min(1, max(0, share)))
        }
        .frame(height: height)
        .background { Capsule().fill(Color.night.opacity(0.75)) }
        .clipShape(Capsule())
        .allowsHitTesting(false)
    }
}

/// What the new form does. It goes away by itself.
private struct FormLine: View {
    let form: Form
    @State private var isSeen = true

    init(form: Form) { self.form = form }

    var body: some View {
        Text(L10n.text("form.\(form.rawValue).how"))
            .font(.forest(17)).multilineTextAlignment(.center)
            .foregroundStyle(Color(uiColor: Theme.tint(form)))
            .shadow(color: .night, radius: 3)
            .opacity(isSeen ? 1 : 0)
            .allowsHitTesting(false)
            .task {
                try? await Task.sleep(for: .seconds(2.6))
                withAnimation(.easeOut(duration: 0.5)) { isSeen = false }
            }
    }
}
