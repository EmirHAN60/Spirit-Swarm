import SwiftUI
import UIKit

/// Connects the menus with the run: what lies over it, what it pays, and what the player keeps.
@MainActor
final class GameModel: ObservableObject {
    enum Screen {
        case menu, pause, revive, result, upgrades, shop, settings
        /// The one question about reminders, or how to allow them again.
        case remind
    }

    struct Result {
        /// The cycle that ended the run, and how many seals broke before it.
        let cycle, seals: Int
        let multiplier: Double
        let peak, harvested, essence: Int
        let end: Swarm.End
        /// Where and how it ended, in one sentence.
        let ending: String
        var isDoubled = false
    }

    /// Nothing while a run is being played.
    @Published private(set) var screen: Screen? = .menu
    @Published private(set) var profile: Profile {
        didSet {
            guard profile != oldValue else { return }
            store.save(profile)
            scene.wear(skin: profile.skin, aura: profile.aura)
        }
    }
    /// The cycle that the main menu shows, or that the run began with.
    @Published private(set) var stage: Int
    @Published private(set) var result: Result?
    /// What the shop and the settings answer.
    @Published private(set) var note = ""
    @Published private(set) var isSoundOn: Bool
    @Published private(set) var areHapticsOn: Bool

    let hud = HUD()
    let scene: GameScene
    let ads: AdService
    let shop: Store
    let notifications: NotificationService
    weak var view: GameSKView?

    private let store: ProfileStore
    private let sounds = SoundPlayer()
    private let haptics = Haptics()
    /// What the broken seals of this run have paid.
    private var earned = 0
    /// Where "Back" leads.
    private var before = Screen.menu
    /// What was pressed before the question about reminders came.
    private var afterReminders: (() -> Void)?

    init(store: ProfileStore = ProfileStore(), ads: AdService? = nil, shop: Store? = nil, notifications: NotificationService? = nil) {
        self.store = store
        self.ads = ads ?? .standard()
        self.shop = shop ?? Store()
        self.notifications = notifications ?? NotificationService(defaults: store.defaults)
        let profile = store.load()
        self.profile = profile
        stage = profile.unlocked
        isSoundOn = store.isSoundOn
        areHapticsOn = store.areHapticsOn
        scene = GameScene(art: Art())
        sounds.isOn = isSoundOn
        haptics.isOn = areHapticsOn
        connect()
        parade()
    }

    private func connect() {
        scene.onStep = { [weak self] swarm in
            guard let self else { return }
            hud.show(swarm)
            for event in swarm.events { for sound in Self.sounds(of: event) { sounds.hear(sound) } }
            haptics.feel(swarm.events)
            if hud.isTicking {
                sounds.hear(hud.values.isLast ? .alarm : .tick)
                haptics.count(isLast: hud.values.isLast)
            }
            for case .won in swarm.events { payForSeal(swarm) }
        }
        scene.onFrame = { [weak self] in self?.sounds.playHeard() }
        hud.seen = store.seenHints
        hud.onSign = { [weak self] in self?.store.seenHints = $0 }
        scene.onEnd = { [weak self] in self?.runEnded($0) }
        ads.hasNoAds = { [weak self] in self?.profile.hasNoAds ?? false }
        ads.onCover = { [weak self] in self?.sounds.setAwake(!$0) }
        shop.onDelivery = { [weak self] in self?.profile.deliver($0, transaction: $1, withGems: $2) }
        shop.onOwned = { [weak self] in self?.profile.setOwned($0) }
        shop.onChange = { [weak self] in self?.objectWillChange.send() }
        notifications.onChange = { [weak self] in self?.objectWillChange.send() }
        notifications.words = { [weak self] in self?.reminderWords($0) ?? ("", "") }
    }

    private static func sounds(of event: SwarmEvent) -> [Sound] {
        switch event {
        case .hit(.foe(.brute), _, _, _, _), .hit(.wall, _, _, _, _), .hit(.seal, _, _, _, _): [.clank]
        case .hit: [.hit]
        case .kill(let kind, _, _): [kind == .brute ? .fell : .kill]
        case .fade: [.fade]
        case .warn: [.warn]
        case .blast: [.blast]
        case .shift(let form, _, _, _): [.shift, form.sound]
        case .link: [.link]
        case .cut: [.cut]
        case .tear: [.tear]
        case .wall: [.wall]
        case .soul: [.soul]
        case .born: [.born]
        case .ritual: [.ritual]
        case .crack: [.crack]
        case .clash: [.clank]
        case .won: [.won]
        case .late: [.late]
        case .lost: [.lost]
        case .gust: [.gust]
        case .burst: [.burst]
        case .pulse: [.pulse]
        case .zap: [.zap]
        case .bolt, .block, .slice, .toss: []
        }
    }

    // MARK: The app

    /// Sounds, prices, ads and reminders get ready in the background. The game does not wait for any of them.
    func startServices() {
        sounds.prepare()
        notifications.renew()
        shop.start()
        ads.start()
        ads.menuAppeared()
        #if DEBUG
        DebugDemo.shared?.open(self)
        #endif
    }

    /// The app came to the front or left it. A run waits in the pause menu, and the time without playing starts again.
    func setAwake(_ isAwake: Bool) {
        if !isAwake { pause() }
        notifications.renew()
        sounds.setAwake(isAwake)
    }

    // MARK: Main menu

    private func parade() {
        scene.start(number: stage, levels: profile.levels, skin: profile.skin, aura: profile.aura, mode: .parade)
    }

    func showStage(_ number: Int) {
        guard (1...profile.unlocked).contains(number) else { return }
        sounds.play(.press)
        stage = number
        parade()
    }

    func open(_ screen: Screen) {
        sounds.play(.press)
        if let now = self.screen, now == .menu || now == .pause { before = now }
        note = ""
        hud.clearMoments()
        self.screen = screen
        if screen == .shop { Task { await shop.load() } }
    }

    func goBack() {
        sounds.play(.press)
        note = ""
        screen = before
    }

    // MARK: Runs

    func play(_ number: Int) {
        sounds.play(.press)
        stage = number
        result = nil
        earned = 0
        scene.start(number: number, levels: profile.levels, skin: profile.skin, aura: profile.aura, mode: .play)
        hud.reset()
        hud.show(scene.swarm)
        screen = nil
    }

    /// Straight into the next try, without an ad.
    func restart() { play(stage) }

    func pause() {
        guard screen == nil else { return }
        scene.letGo()
        scene.mode = .held
        screen = .pause
    }

    func resume() {
        guard screen == .pause else { return }
        sounds.play(.press)
        screen = nil
        scene.mode = .play
    }

    private func runEnded(_ swarm: Swarm) {
        if swarm.phase == .lost, !swarm.wasRevived, ads.isVideoReady {
            screen = .revive
        } else {
            finish(swarm)
        }
    }

    /// A broken seal pays at once, so nothing is lost when the app closes in the middle of a run.
    private func payForSeal(_ swarm: Swarm) {
        guard let seal = swarm.broken.last else { return }
        earned += profile.finish(
            stage: seal.number, isWon: true, stars: seal.stars, spirits: seal.spirits, share: 1, multiplier: seal.multiplier
        )
    }

    private func finish(_ swarm: Swarm) {
        earned += profile.finish(
            stage: swarm.stage.number, isWon: false, stars: 0, spirits: swarm.count, share: swarm.share, multiplier: swarm.multiplier
        )
        result = Result(
            cycle: swarm.stage.number, seals: swarm.broken.count, multiplier: swarm.multiplier, peak: swarm.peak,
            harvested: swarm.harvested, essence: earned,
            end: swarm.end ?? .lost, ending: L10n.ending(swarm)
        )
        ads.runEnded()
        hud.clearMoments()
        screen = .result
    }

    func watchToRevive() {
        ads.showVideo { [weak self] in self?.answerRevive($0) }
    }

    func answerRevive(_ isGranted: Bool) {
        guard screen == .revive else { return }
        guard isGranted else { return finish(scene.swarm) }
        hud.clearMoments()
        screen = nil
        scene.revive()
    }

    func doubleEssence() {
        guard let result, !result.isDoubled else { return }
        ads.showVideo { [weak self] isEarned in
            guard let self, isEarned, self.result?.isDoubled == false else { return }
            self.result?.isDoubled = true
            profile.addEssence(result.essence)
        }
    }

    /// A new swarm from the last cycle on. Now and then an ad comes first, but whatever happens to it, the path opens.
    func goOn() {
        guard let cycle = result?.cycle else { return }
        askAboutReminders { [weak self] in
            self?.ads.between {
                guard let self else { return }
                self.play(cycle)
            }
        }
    }

    func leave() {
        // Leaving in the middle of a run is not a break between runs.
        guard let result else {
            stage = min(scene.swarm.stage.number, profile.unlocked)
            return showMenu()
        }
        askAboutReminders { [weak self] in
            self?.ads.between {
                guard let self else { return }
                self.stage = min(result.cycle, self.profile.unlocked)
                self.showMenu()
            }
        }
    }

    private func showMenu() {
        result = nil
        parade()
        screen = .menu
    }

    // MARK: Upgrades and looks

    func raise(_ upgrade: Upgrade) {
        if profile.raise(upgrade) { sounds.play(.buy) }
    }

    func take(_ slot: Profile.Slot, _ id: String) {
        let isNew = !profile.has(slot, id)
        note = profile.take(slot, id) ? "" : L10n.text("missing")
        if note.isEmpty { sounds.play(isNew ? .buy : .press) }
    }

    // MARK: Store

    func buy(_ product: ShopProduct) {
        note = ""
        Task {
            switch await shop.buy(product, in: view?.window?.windowScene) {
            case .purchased: sounds.play(.buy)
            case .cancelled: break
            case .pending: note = L10n.text("store.pending")
            case .failed: note = L10n.text("store.failed")
            }
        }
    }

    func restorePurchases() {
        note = ""
        Task {
            do {
                note = L10n.text(try await shop.restore() > 0 ? "restore.done" : "restore.none")
            } catch {
                note = L10n.text("store.offline")
            }
        }
    }

    func clearNote() { note = "" }

    // MARK: Settings

    func switchSound() {
        isSoundOn.toggle()
        store.isSoundOn = isSoundOn
        sounds.isOn = isSoundOn
        sounds.play(.press)
    }

    func switchHaptics() {
        areHapticsOn.toggle()
        store.areHapticsOn = areHapticsOn
        haptics.isOn = areHapticsOn
    }

    func switchReminders() {
        if notifications.isOn {
            notifications.turnOff()
        } else if notifications.access == .refused {
            screen = .remind
        } else {
            Task { await notifications.turnOn() }
        }
    }

    // MARK: Reminders

    /// After the first freed shrine the game asks once whether it may remind. Then `next` goes on, whatever the answer is.
    private func askAboutReminders(then next: @escaping () -> Void) {
        guard let result, result.seals > 0, notifications.shouldAsk else { return next() }
        afterReminders = next
        screen = .remind
    }

    @discardableResult
    func answerReminders(_ isYes: Bool) -> Task<Void, Never>? {
        guard screen == .remind else { return nil }
        guard isYes else {
            // From the settings, "Not now" only closes the way to the settings of iOS.
            if afterReminders != nil { notifications.decline() }
            leaveReminders()
            return nil
        }
        if notifications.access == .refused {
            // Only the settings of iOS can allow them again.
            notifications.waitForSettings()
            if let settings = URL(string: UIApplication.openNotificationSettingsURLString) { UIApplication.shared.open(settings) }
            leaveReminders()
            return nil
        }
        return Task {
            await notifications.turnOn()
            leaveReminders()
        }
    }

    private func leaveReminders() {
        guard screen == .remind else { return }
        let next = afterReminders
        afterReminders = nil
        if let next { next() } else { screen = .settings }
    }

    private func reminderWords(_ kind: Reminder.Kind) -> (title: String, body: String) {
        switch kind {
        case .rested: (L10n.text("remind.rested.title"), L10n.text("remind.rested.body"))
        case .comeback: (L10n.text("remind.comeback.title"), L10n.reminderPath(to: profile.unlocked))
        }
    }

    #if DEBUG
    /// For pictures of a screen that needs a longer way.
    func showForPicture(_ screen: Screen) { self.screen = screen }
    #endif
}
