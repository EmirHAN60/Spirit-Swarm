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
                if hud.values.isAtShrine {
                    SealBar(values: hud.values).padding(.top, 8)
                } else {
                    track(Double(hud.values.way) / 100, color: .cream, height: 6).padding(.top, 8).accessibilityHidden(true)
                }
                if let line = hud.line, !hud.values.isInDanger { BriefLine(words: line, tint: tint).id(hud.lines).padding(.top, 12) }
                Spacer()
                hint
                link.padding(.top, 12)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background { if hud.values.isInDanger { DangerEdge(seconds: hud.values.seconds, isLast: hud.values.isLast) } }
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
                    .keyframeAnimator(initialValue: 1.0, trigger: hud.values.gates) { number, size in
                        number.scaleEffect(size)
                    } keyframes: { _ in
                        CubicKeyframe(1.35, duration: 0.11)
                        CubicKeyframe(0.94, duration: 0.14)
                        CubicKeyframe(1, duration: 0.13)
                    }
                levelDots
            }
            .shadow(color: .night, radius: 4)
            .allowsHitTesting(false)
            Spacer()
            multiplier
        }
    }

    /// It grows with every broken seal.
    private var multiplier: some View {
        Text(verbatim: hud.values.multiplier > 1 ? "×" + hud.values.multiplier.formatted() : "")
            .font(.forest(21, .bold)).lineLimit(1).fixedSize().foregroundStyle(Color(uiColor: Theme.warm))
            .shadow(color: .night, radius: 3)
            .keyframeAnimator(initialValue: 1.0, trigger: hud.values.multiplier) { number, size in
                number.scaleEffect(size, anchor: .trailing)
            } keyframes: { _ in
                CubicKeyframe(1.6, duration: 0.12)
                CubicKeyframe(1, duration: 0.3)
            }
            .frame(width: 48, height: 48, alignment: .trailing)
            .allowsHitTesting(false)
            .accessibilityLabel(L10n.text("multiplier"))
            .accessibilityValue(Text(hud.values.multiplier, format: .number))
    }

    /// One dot for each level. The color and the shape of the swarm tell the form.
    private var levelDots: some View {
        HStack(spacing: 5) { ForEach(0..<hud.values.level, id: \.self) { _ in Circle().fill(tint).frame(width: 7, height: 7) } }
            .frame(height: 14)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(formName)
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
        track(Double(hud.values.energy) / 50, color: tint, height: 9)
        .shadow(color: hud.values.isLinked ? tint : .clear, radius: 7)
        .frame(width: 210)
        .opacity(hud.values.needsLink ? 1 : 0)
        .animation(.easeOut(duration: 0.25), value: hud.values.needsLink)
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

/// The edge of the screen lights up red with each of the last seconds.
private struct DangerEdge: View {
    let seconds: Int
    let isLast: Bool
    @Environment(\.accessibilityReduceMotion) private var isCalm

    init(seconds: Int, isLast: Bool) {
        self.seconds = seconds
        self.isLast = isLast
    }

    var body: some View {
        let steady: Double? = isCalm ? 0.5 : nil, strength = isLast ? 1 : 0.6
        return edge
            .keyframeAnimator(initialValue: 0.2, trigger: seconds) { edge, light in
                edge.opacity(steady ?? light * strength)
            } keyframes: { _ in
                CubicKeyframe(1, duration: 0.08)
                CubicKeyframe(0.2, duration: 0.85)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var edge: some View {
        let width: CGFloat = isLast ? 58 : 40
        return ZStack {
            side(.top, .bottom).frame(height: width).frame(maxHeight: .infinity, alignment: .top)
            side(.bottom, .top).frame(height: width).frame(maxHeight: .infinity, alignment: .bottom)
            side(.leading, .trailing).frame(width: width).frame(maxWidth: .infinity, alignment: .leading)
            side(.trailing, .leading).frame(width: width).frame(maxWidth: .infinity, alignment: .trailing)
        }
    }

    private func side(_ from: UnitPoint, _ to: UnitPoint) -> some View {
        LinearGradient(colors: [Color(uiColor: Theme.alarm), Color(uiColor: Theme.alarm).opacity(0)], startPoint: from, endPoint: to)
    }
}

/// What is left of the seal, with a mark at each third, and the seconds that are left for it.
private struct SealBar: View {
    let values: HUD.Values
    @Environment(\.accessibilityReduceMotion) private var isCalm

    init(values: HUD.Values) { self.values = values }

    private var alarm: Color { Color(uiColor: Theme.alarm) }
    private var isBeat: Bool { !isCalm && values.seconds % 2 == 0 }
    private var clockColor: Color {
        guard values.isLate else { return .night.opacity(0.8) }
        return values.isLast ? alarm : Color(uiColor: Theme.deep(.fire))
    }

    var body: some View {
        // How far the clock jumps with each of the last seconds. The last three jump higher.
        let high = !values.isInDanger || isCalm ? 0 : values.isLast ? 0.35 : 0.14
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.text("seal")).font(.forest(16)).foregroundStyle(Color.cream).shadow(color: .night, radius: 3)
                GeometryReader { space in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color(uiColor: Theme.lime)).frame(width: space.size.width * CGFloat(values.seal) / 200)
                        ForEach(1..<3, id: \.self) { third in
                            Color.night.frame(width: 3).offset(x: space.size.width * CGFloat(third) / 3 - 1.5)
                        }
                    }
                }
                .frame(height: 14)
                .background { Capsule().fill(Color.night.opacity(0.8)) }
                .clipShape(Capsule())
                .overlay { Capsule().stroke(values.isInDanger ? alarm : Color.night, lineWidth: 2) }
                .shadow(color: values.isInDanger ? alarm : .clear, radius: isBeat ? 9 : 2)
            }
            Text("\(values.seconds)")
                .font(.forest(32, .bold)).monospacedDigit().foregroundStyle(Color.cream)
                .frame(width: 58, height: 50)
                .background(clockColor, in: RoundedRectangle(cornerRadius: 14))
                .overlay { RoundedRectangle(cornerRadius: 14).stroke(Color.cream, lineWidth: 2) }
                .keyframeAnimator(initialValue: 0.0, trigger: values.seconds) { clock, jump in
                    clock.scaleEffect(1 + jump * high)
                } keyframes: { _ in
                    CubicKeyframe(1, duration: 0.08)
                    CubicKeyframe(0, duration: 0.4)
                }
        }
        .animation(.easeOut(duration: 0.25), value: values.seconds)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.text("seal"))
        .accessibilityValue(Text(Double(values.seal) / 200, format: .percent.precision(.fractionLength(0))) + Text(verbatim: ", \(values.seconds)"))
    }
}

/// What the new form does, what the last charge is about, or which cycle begins. It goes away by itself.
private struct BriefLine: View {
    let words: String
    let tint: Color
    @State private var isSeen = true

    init(words: String, tint: Color) {
        self.words = words
        self.tint = tint
    }

    var body: some View {
        Text(words)
            .font(.forest(17)).multilineTextAlignment(.center)
            .foregroundStyle(tint)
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
        }
    }

    private var hand: some View { symbol("hand.point.up.left.fill", 42, .cream) }
    private var ring: some View { Circle().stroke(tint, lineWidth: 4).frame(width: 52, height: 52).offset(x: -8, y: -20) }

    private func symbol(_ name: String, _ size: CGFloat, _ color: Color) -> some View {
        Image(systemName: name).font(.system(size: size, weight: .bold)).foregroundStyle(color)
    }
}
