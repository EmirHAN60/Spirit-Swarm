import SwiftUI

/// The panel over the game, whichever it is.
struct MenuView: View {
    @ObservedObject var model: GameModel

    var body: some View {
        if let screen = model.screen {
            ZStack {
                shade(screen).ignoresSafeArea()
                panel(screen).padding(.horizontal, 16).padding(.vertical, 14)
            }
        }
    }

    @ViewBuilder
    private func shade(_ screen: GameModel.Screen) -> some View {
        if screen == .menu {
            LinearGradient(colors: [.night.opacity(0.7), .clear, .night.opacity(0.55)], startPoint: .top, endPoint: .bottom)
        } else {
            Color.night.opacity(0.6)
        }
    }

    @ViewBuilder
    private func panel(_ screen: GameModel.Screen) -> some View {
        switch screen {
        case .menu: MainMenu(model: model)
        case .pause: PauseMenu(model: model)
        case .revive: ReviveMenu(model: model)
        case .result: ResultMenu(model: model)
        case .upgrades: UpgradesMenu(model: model)
        case .shop: ShopView(model: model)
        case .settings: SettingsMenu(model: model)
        case .remind: ReminderMenu(model: model)
        }
    }
}

private struct MainMenu: View {
    @ObservedObject var model: GameModel

    var body: some View {
        VStack(spacing: 0) {
            MoneyRow(profile: model.profile)
            VStack(spacing: 2) {
                Text(L10n.text("title")).font(.forest(54, .bold)).lineLimit(1).minimumScaleFactor(0.6).accessibilityAddTraits(.isHeader)
                Text(L10n.text("subtitle")).font(.forest(21)).foregroundStyle(Color(uiColor: Theme.essence))
            }
            .foregroundStyle(Color.cream)
            .shadow(color: .night, radius: 6, y: 3)
            .padding(.top, 36)
            Spacer()
            Sheet {
                stage
                Button(L10n.text("play")) { model.play(model.stage) }.buttonStyle(StoneButton(look: .main))
                HStack(spacing: 8) {
                    Button(L10n.text("upgrades")) { model.open(.upgrades) }
                    Button(L10n.text("shop")) { model.open(.shop) }
                    Button(L10n.text("settings")) { model.open(.settings) }
                }
                .buttonStyle(StoneButton())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            }
        }
    }

    private var stage: some View {
        HStack {
            arrow("chevron.left", "stage.previous", to: model.stage - 1)
            VStack(spacing: 3) {
                Text(L10n.text("stage", model.stage)).font(.forest(21, .bold))
                Text(L10n.stageName(model.stage)).foregroundStyle(Color.softText).multilineTextAlignment(.center)
                StarRow(count: model.profile.best[model.stage] ?? 0)
            }
            .frame(maxWidth: .infinity)
            arrow("chevron.right", "stage.next", to: model.stage + 1)
        }
    }

    private func arrow(_ image: String, _ label: String, to number: Int) -> some View {
        Button { model.showStage(number) } label: { Image(systemName: image).frame(width: 24, height: 32) }
            .buttonStyle(StoneButton(isWide: false))
            .disabled(number < 1 || number > model.profile.unlocked)
            .accessibilityLabel(L10n.text(label))
    }
}

private struct PauseMenu: View {
    @ObservedObject var model: GameModel

    var body: some View {
        Sheet {
            SheetTitle("paused")
            Button(L10n.text("resume")) { model.resume() }.buttonStyle(StoneButton(look: .main))
            Group {
                Button(L10n.text("restart")) { model.restart() }
                Button(L10n.text("settings")) { model.open(.settings) }
                Button(L10n.text("menu")) { model.leave() }
            }
            .buttonStyle(StoneButton())
        }
    }
}

private struct ReviveMenu: View {
    @ObservedObject var model: GameModel

    var body: some View {
        Sheet {
            SheetTitle((model.scene.swarm.end ?? .lost).rawValue)
            Text(L10n.ending(model.scene.swarm)).multilineTextAlignment(.center)
            Image("spirit-group").resizable().scaledToFit().frame(width: 92, height: 92).accessibilityHidden(true)
            Text(L10n.text("revive.title")).font(.forest(19, .bold)).padding(.top, 6)
            Text(L10n.text(model.scene.swarm.count > 0 ? "revive.late" : "revive.how")).multilineTextAlignment(.center)
            Button(L10n.text("revive.yes")) { model.watchToRevive() }.buttonStyle(StoneButton(look: .main))
            Button(L10n.text("revive.no")) { model.answerRevive(false) }.buttonStyle(StoneButton())
        }
    }
}

private struct ResultMenu: View {
    @ObservedObject var model: GameModel

    var body: some View {
        if let result = model.result {
            Sheet {
                SheetTitle(result.end.rawValue)
                Text(result.ending).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                row("cycle.reached", "\(result.cycle)")
                row("seals", "\(result.seals)")
                row("multiplier", "×" + result.multiplier.formatted())
                row("spirits.most", "\(result.peak)")
                row("harvested", "\(result.harvested)")
                Text(L10n.text("essence.earned", result.essence * (result.isDoubled ? 2 : 1)))
                    .font(.forest(25, .bold)).foregroundStyle(Color(uiColor: Theme.essence))
                if result.isDoubled {
                    Text(L10n.text("essence.doubled"))
                } else if model.ads.isVideoReady {
                    Button(L10n.text("essence.double")) { model.doubleEssence() }.buttonStyle(StoneButton())
                }
                Button(L10n.text("again")) { model.restart() }.buttonStyle(StoneButton(look: .main))
                if result.seals > 0 { Button(L10n.text("next", result.cycle)) { model.goOn() }.buttonStyle(StoneButton()) }
                Button(L10n.text("menu")) { model.leave() }.buttonStyle(StoneButton())
            }
        }
    }

    private func row(_ key: String, _ value: String) -> some View {
        HStack {
            Text(L10n.text(key)).foregroundStyle(Color.softText)
            Spacer()
            Text(value).monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}

private struct UpgradesMenu: View {
    @ObservedObject var model: GameModel

    var body: some View {
        Sheet(isTall: true) {
            SheetHeader(title: "upgrades") { model.goBack() }
            MoneyRow(profile: model.profile)
            ScrollView {
                ForEach(Upgrade.allCases) { upgrade in
                    row(upgrade)
                    Divider()
                }
            }
        }
    }

    private func row(_ upgrade: Upgrade) -> some View {
        let cost = model.profile.cost(upgrade), level = model.profile.levels[upgrade]
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.text("upgrade.\(upgrade.rawValue)"))
                Text(L10n.text("upgrade.\(upgrade.rawValue).how")).font(.forest(15)).foregroundStyle(Color.softText)
                Text(L10n.text("level", level)).font(.forest(15)).foregroundStyle(Color.softText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button { model.raise(upgrade) } label: {
                Text(cost.map { $0.formatted() } ?? L10n.text("full")).frame(minWidth: 64)
            }
            .buttonStyle(StoneButton(look: .essence, isWide: false))
            .disabled(cost.map { $0 > model.profile.essence } ?? true)
            .accessibilityLabel("\(L10n.text("upgrade.\(upgrade.rawValue)")), \(cost.map { "\($0) \(L10n.text("essence"))" } ?? L10n.text("full"))")
        }
        .padding(.vertical, 8)
    }
}

private struct SettingsMenu: View {
    @ObservedObject var model: GameModel

    var body: some View {
        Sheet {
            SheetHeader(title: "settings") { model.goBack() }
            row("sound", isOn: model.isSoundOn) { model.switchSound() }
            row("haptics", isOn: model.areHapticsOn) { model.switchHaptics() }
            row("reminders", isOn: model.notifications.isOn) { model.switchReminders() }
            Button(L10n.text("restore")) { model.restorePurchases() }.buttonStyle(StoneButton())
            if model.ads.needsPrivacyEntry {
                Button(L10n.text("privacy")) { model.ads.showPrivacyOptions() }.buttonStyle(StoneButton())
            }
            if !model.note.isEmpty {
                Text(model.note).font(.forest(15)).foregroundStyle(Color(uiColor: Theme.main)).multilineTextAlignment(.center)
            }
        }
    }

    private func row(_ key: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        Toggle(L10n.text(key), isOn: Binding(get: { isOn }, set: { _ in action() }))
            .tint(Color(uiColor: Theme.essenceButton))
            .frame(minHeight: 48)
    }
}

/// Before iOS asks: what the reminders are, and an easy way past them. Or, after a refusal, the way to the settings of iOS.
private struct ReminderMenu: View {
    @ObservedObject var model: GameModel

    private var isBlocked: Bool { model.notifications.access == .refused }

    var body: some View {
        Sheet {
            SheetTitle(isBlocked ? "remind.blocked" : "remind.title")
            Text(L10n.text(isBlocked ? "remind.blocked.how" : "remind.how")).multilineTextAlignment(.center)
            Button(L10n.text(isBlocked ? "remind.settings" : "remind.yes")) { model.answerReminders(true) }.buttonStyle(StoneButton(look: .main))
            Button(L10n.text("remind.no")) { model.answerReminders(false) }.buttonStyle(StoneButton())
        }
    }
}
