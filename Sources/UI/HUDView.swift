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
            if let sign = hud.sign { SignView(hint: sign, tint: tint).id(sign).transition(.opacity) }
        }
        .frame(height: 92)
        .animation(.easeOut(duration: 0.3), value: hud.sign)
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
                try? await Task.sleep(for: .seconds(1.5))
                withAnimation(.easeOut(duration: 0.5)) { isSeen = false }
            }
    }
}

/// A gesture without words: a hand, and what it should do.
private struct SignView: View {
    let hint: Hint
    let tint: Color
    @State private var isMoved = false
    @Environment(\.accessibilityReduceMotion) private var isCalm

    init(hint: Hint, tint: Color) {
        self.hint = hint
        self.tint = tint
    }

    var body: some View {
        picture
            .shadow(color: .night, radius: 3, y: 2)
            .onAppear {
                guard !isCalm else { return }
                withAnimation(.easeInOut(duration: 0.75).repeatForever(autoreverses: true)) { isMoved = true }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(L10n.text("hint.\(hint.rawValue)"))
    }

    @ViewBuilder private var picture: some View {
        switch hint.gesture {
        case .drag:
            VStack(spacing: 4) {
                symbol("arrow.left.and.right", 30, tint)
                hand.offset(x: isMoved ? 16 : -16)
            }
        case .hold:
            hand.background(alignment: .top) { ring.scaleEffect(isMoved ? 0.5 : 1.2) }
        case .release:
            hand.offset(y: isMoved ? 10 : 0).background(alignment: .top) { ring.scaleEffect(isMoved ? 1.2 : 0.5) }
        case .stand:
            VStack(spacing: 2) {
                symbol("arrow.down", 32, tint).offset(y: isMoved ? 4 : -5)
                Ellipse().stroke(tint, style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [9, 8])).frame(width: 66, height: 28)
            }
        case .up:
            symbol("arrow.up", 52, tint).offset(y: isMoved ? -6 : 8)
        }
    }

    private var hand: some View { symbol("hand.point.up.left.fill", 42, .cream) }
    private var ring: some View { Circle().stroke(tint, lineWidth: 4).frame(width: 52, height: 52).offset(x: -8, y: -20) }

    private func symbol(_ name: String, _ size: CGFloat, _ color: Color) -> some View {
        Image(systemName: name).font(.system(size: size, weight: .bold)).foregroundStyle(color)
    }
}
