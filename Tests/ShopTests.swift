import SpriteKit
import StoreKitTest
import XCTest
@testable import SpiritSwarm

/// Essence, gems, looks, purchases, and ads that fail. Nothing here may ever hold up the game.
@MainActor
final class ShopTests: XCTestCase {
    private var defaults: UserDefaults!

    override func setUp() async throws {
        defaults = try XCTUnwrap(UserDefaults(suiteName: "ShopTests"))
        defaults.removePersistentDomain(forName: "ShopTests")
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: "ShopTests")
    }

    // MARK: Profile

    func testEssenceBuysUpgradesAndLooks() {
        var profile = Profile()
        XCTAssertFalse(profile.raise(.start))
        XCTAssertFalse(profile.take(.skin, "leaf"))
        profile.addEssence(560)
        XCTAssertTrue(profile.take(.skin, "leaf"))
        XCTAssertEqual(profile.skin, "leaf")
        XCTAssertTrue(profile.raise(.start))
        XCTAssertEqual(profile.essence, 0)
        XCTAssertEqual(profile.levels.start, 1)
        XCTAssertTrue(profile.take(.skin, "wisp"))
        XCTAssertTrue(profile.take(.skin, "leaf"), "Bought once, worn as often as you like")
        XCTAssertFalse(profile.take(.skin, "fox"), "Costs gems")
        XCTAssertFalse(profile.take(.aura, "nothing"))
    }

    func testUpgradesEnd() {
        var profile = Profile()
        profile.addEssence(1_000_000)
        for upgrade in Upgrade.allCases {
            var last = 0
            while let cost = profile.cost(upgrade) {
                XCTAssertGreaterThan(cost, last)
                last = cost
                XCTAssertTrue(profile.raise(upgrade))
            }
            XCTAssertEqual(profile.levels[upgrade], upgrade.levels)
            XCTAssertFalse(profile.raise(upgrade))
        }
    }

    func testAWinOpensTheNextStageAndPaysMoreTheFirstTime() {
        var profile = Profile()
        XCTAssertEqual(profile.finish(stage: 1, isWon: false, stars: 0, spirits: 0, share: 0.5), 12)
        XCTAssertEqual(profile.unlocked, 1)
        XCTAssertEqual(profile.finish(stage: 1, isWon: true, stars: 2, spirits: 40, share: 1), 79)
        XCTAssertEqual(profile.finish(stage: 1, isWon: true, stars: 1, spirits: 40, share: 1), 39)
        XCTAssertEqual(profile.finish(stage: 1, isWon: true, stars: 1, spirits: 40, share: 1, multiplier: 1.5), 58)
        XCTAssertEqual(profile.unlocked, 2)
        XCTAssertEqual(profile.best[1], 2, "The best result stays")
        XCTAssertEqual(profile.gems, 0, "Playing never gives gems")
    }

    func testAPurchaseArrivesOnceAndARefundTakesItOff() throws {
        var profile = Profile()
        let bundle = try XCTUnwrap(ShopProduct.all.first { $0.id == "foxfire" })
        profile.deliver(bundle, transaction: 7)
        profile.deliver(bundle, transaction: 7)
        XCTAssertEqual(profile.gems, 300)
        XCTAssertEqual(profile.skin, "fox")
        XCTAssertEqual(profile.aura, "rune")
        XCTAssertTrue(profile.hasNoAds)
        profile.setOwned([])
        XCTAssertEqual(profile.skin, "wisp")
        XCTAssertFalse(profile.hasNoAds)
    }

    func testTheProfileIsSavedAndOldOrBrokenDataLoads() {
        let store = ProfileStore(defaults: defaults)
        var profile = Profile()
        profile.addEssence(700)
        _ = profile.finish(stage: 1, isWon: true, stars: 3, spirits: 60, share: 1)
        XCTAssertTrue(profile.take(.aura, "petal"))
        store.save(profile)
        XCTAssertEqual(store.load(), profile)
        defaults.set(Data(#"{"essence":25,"skin":"gone"}"#.utf8), forKey: "profile")
        XCTAssertEqual(store.load().essence, 25)
        XCTAssertEqual(store.load().skin, "wisp")
        defaults.set(Data("nonsense".utf8), forKey: "profile")
        XCTAssertEqual(store.load(), Profile())
    }

    func testTheCatalogFitsTogether() {
        for product in ShopProduct.all {
            if let skin = product.skin { XCTAssertNotNil(Profile.price(.skin, skin)) }
            if let aura = product.aura { XCTAssertNotNil(Profile.price(.aura, aura)) }
        }
        XCTAssertEqual(Set(ShopProduct.all.map(\.id)).count, ShopProduct.all.count)
        let art = Art()
        for skin in Skin.all {
            XCTAssertNotEqual(L10n.text("skin.\(skin.id)"), "skin.\(skin.id)")
            for form in ["none"] + Form.allCases.map(\.rawValue) {
                XCTAssertEqual(art.texture("spirit-\(skin.id)-\(form)").size().width, 48, accuracy: 0.5)
            }
        }
        for name in [
            "wall0", "wallbroken", "white-brute", "impcrooked", "seal0", "seal1", "seal2", "sealbroken", "shard", "shrinefree",
            "white-seal2", "tether", "rope", "rail", "bridgeedge", "post", "lantern", "flame", "gust", "ember", "scorch", "ward", "slab", "shackle", "arc1", "rim-earth", "emblem-fire", "gate-lightning", "gate-lightning-painted", "gate-air", "gate-fire", "gate-earth"
        ] {
            XCTAssertGreaterThan(art.texture(name).size().height, 5, name)
        }
        // bridge.png is square and the floor repeats it every 384 units, also before the start of the path.
        let strip = art.bridgeStrip(at: 0, length: 32).size()
        XCTAssertGreaterThan(strip.width, 300)
        XCTAssertEqual(strip.width / strip.height, 12, accuracy: 0.1)
        XCTAssertEqual(art.bridgeStrip(at: -8, length: 8).textureRect().minY, 376.0 / 384, accuracy: 0.001)
        XCTAssertTrue(art.bridgeStrip(at: 392, length: 8) === art.bridgeStrip(at: 8, length: 8))
        // Far away a smaller copy shows the same stones.
        let far = art.bridgeStrip(at: 256, length: 128, pixels: 150)
        XCTAssertEqual(far.size().width, 128, accuracy: 0.5)
        XCTAssertEqual(far.textureRect().minY, 256.0 / 384, accuracy: 0.001)
        // The cut-out layers of the painted shrine keep their shape.
        for layer in Backdrop.plan {
            let size = SKTexture(imageNamed: layer.name).size()
            XCTAssertEqual(size.width / size.height, layer.width / layer.height, accuracy: 0.02, layer.name)
        }
        for piece in SideBridges.Piece.allCases where piece != .deck {
            let size = SKTexture(imageNamed: piece.rawValue).size()
            XCTAssertEqual(size.width / size.height, piece.size.width / piece.size.height, accuracy: 0.1, piece.rawValue)
        }
        for aura in Aura.all { XCTAssertEqual(art.texture("aura-\(aura.id)").size().width, 200, accuracy: 0.5) }
    }

    // MARK: Ads

    private final class TestAds: AdProvider {
        var isVideoReady = true, isBreakReady = true, isEarned = true, answers = true
        var videos = 0, breaks = 0
        let needsPrivacyEntry = false
        func start() {}
        func askForConsent(from presenter: UIViewController) {}
        func showPrivacyOptions(from presenter: UIViewController) {}
        func showVideo(from presenter: UIViewController, completion: @escaping (Bool) -> Void) {
            videos += 1
            if answers { completion(isEarned) }
        }
        func showBreak(from presenter: UIViewController, completion: @escaping () -> Void) {
            breaks += 1
            if answers { completion() }
        }
    }

    private func makeGame(_ provider: TestAds?) -> (model: GameModel, ads: AdService) {
        let ads = AdService(provider: provider)
        ads.presenter = { UIViewController() }
        return (GameModel(store: ProfileStore(defaults: defaults), ads: ads, shop: Store(prefix: "", defaults: defaults)), ads)
    }

    /// A run that broke this many seals and then ended for good.
    static func ended(_ number: Int, seals: Int) -> Swarm {
        var swarm = Swarm(number: number)
        for _ in 0..<seals {
            swarm.events = []
            swarm.breakSeal()
        }
        swarm.phase = .lost
        swarm.revive()
        swarm.phase = .lost
        return swarm
    }

    private func end(_ model: GameModel, seals: Int) {
        let swarm = Self.ended(model.stage, seals: seals)
        if seals > 0 { model.scene.onStep(swarm) }
        model.scene.onEnd(swarm)
        if model.screen == .revive { model.answerRevive(false) }
    }

    func testAdsComeOnlyBetweenRunsAndNotTooOften() {
        let provider = TestAds(), (model, ads) = makeGame(provider)
        let start = ProcessInfo.processInfo.systemUptime
        ads.now = { start + 1000 }
        for _ in 0..<3 {
            model.play(1)
            end(model, seals: 0)
            model.restart()
            XCTAssertEqual(provider.breaks, 0, "Never on a retry")
            XCTAssertNil(model.screen)
        }
        model.pause()
        model.leave()
        XCTAssertEqual(provider.breaks, 0, "Never out of a run")
        model.play(1)
        end(model, seals: 1)
        model.goOn()
        XCTAssertEqual(provider.breaks, 1)
        XCTAssertEqual(model.stage, 2)
        for _ in 0..<3 {
            end(model, seals: 1)
            model.leave()
            model.play(1)
        }
        XCTAssertEqual(provider.breaks, 1, "At most every three minutes")
        ads.now = { start + 2000 }
        model.shop.onOwned(["noads"])
        end(model, seals: 1)
        model.goOn()
        XCTAssertEqual(provider.breaks, 1, "Remove Ads")
        XCTAssertTrue(model.ads.isVideoReady, "Chosen videos stay")
    }

    func testAnAdThatNeverAnswersDoesNotHoldTheGame() {
        let provider = TestAds(), (model, ads) = makeGame(provider)
        provider.answers = false
        let start = ProcessInfo.processInfo.systemUptime
        ads.now = { start + 1000 }
        ads.runEnded()
        model.play(1)
        end(model, seals: 1)
        model.goOn()
        XCTAssertEqual(model.screen, .result)
        model.goOn()
        XCTAssertNil(model.screen, "The next press goes on without it")
        XCTAssertEqual(model.stage, 2)
    }

    func testVideosPayOnlyWhenWatched() {
        let provider = TestAds(), (model, _) = makeGame(provider)
        model.play(1)
        end(model, seals: 1)
        let essence = model.profile.essence
        provider.isEarned = false
        model.doubleEssence()
        XCTAssertEqual(model.profile.essence, essence)
        provider.isEarned = true
        model.doubleEssence()
        model.doubleEssence()
        XCTAssertEqual(model.profile.essence, essence * 2)

        model.play(1)
        var swarm = Swarm(number: 1)
        swarm.phase = .lost
        model.scene.onEnd(swarm)
        XCTAssertEqual(model.screen, .revive)
        model.watchToRevive()
        XCTAssertNil(model.screen)
    }

    func testEverythingWorksOffline() {
        let (model, _) = makeGame(nil)
        model.play(1)
        end(model, seals: 0)
        XCTAssertEqual(model.screen, .result, "No video, no question")
        model.restart()
        end(model, seals: 1)
        model.goOn()
        XCTAssertNil(model.screen)
        XCTAssertEqual(model.stage, 2)
        model.pause()
        model.open(.shop)
        XCTAssertNil(model.shop.price(ShopProduct.all[0]))
        model.goBack()
        XCTAssertEqual(model.screen, .pause)
        model.resume()
        XCTAssertNil(model.screen)
    }

    /// The whole way through the scene, with its clock but without a screen.
    func testTheSceneRunsAndEnds() {
        let (model, _) = makeGame(nil)
        model.play(1)
        model.scene.arrange(size: CGSize(width: 390, height: 844), insets: UIEdgeInsets(top: 59, left: 0, bottom: 34, right: 0))
        model.scene.touch()
        model.scene.pull(60)
        for _ in 0..<30 { model.scene.advance(1.0 / 60) }
        XCTAssertGreaterThan(model.scene.swarm.x, 30)
        XCTAssertTrue(model.scene.swarm.isHeld)
        model.pause()
        let y = model.scene.swarm.y
        for _ in 0..<30 { model.scene.advance(1.0 / 60) }
        XCTAssertEqual(model.scene.swarm.y, y, "Paused")
        model.resume()
        for _ in 0..<(60 * 600) where model.screen == nil { model.scene.advance(1.0 / 60) }
        XCTAssertEqual(model.screen, .result)
    }

    /// A broken seal opens no panel and pays at once.
    func testABrokenSealGoesStraightOn() throws {
        let (model, _) = makeGame(nil)
        model.play(1)
        model.scene.onStep(Self.ended(1, seals: 1))
        XCTAssertNil(model.screen)
        let paid = model.profile.essence
        XCTAssertGreaterThan(paid, 0)
        XCTAssertEqual(model.profile.unlocked, 2)
        XCTAssertEqual(model.hud.values.multiplier, 1.5)
        model.scene.onEnd(Self.ended(1, seals: 1))
        let result = try XCTUnwrap(model.result)
        XCTAssertEqual(result.seals, 1)
        XCTAssertEqual(result.cycle, 2)
        XCTAssertEqual(result.essence, model.profile.essence, "The seal and the last path together")
        XCTAssertGreaterThan(result.essence, paid)
    }

    // MARK: StoreKit

    /// Xcode's local App Store. No money and no account are involved.
    private func makeSession() throws -> SKTestSession {
        let session = try SKTestSession(configurationFileNamed: "SpiritSwarm")
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        return session
    }

    private func waitUntil(_ what: String, _ condition: () -> Bool) async throws {
        for _ in 0..<100 {
            if condition() { return }
            try await Task.sleep(for: .milliseconds(200))
        }
        XCTFail("Timed out before \(what)")
    }

    func testBuyingRestoringAndRefunding() async throws {
        let session = try makeSession()
        defer { session.clearTransactions() }
        let store = Store(defaults: defaults, mayPretend: false)
        var profile = Profile()
        store.onDelivery = { profile.deliver($0, transaction: $1, withGems: $2) }
        store.onOwned = { profile.setOwned($0) }
        store.start()
        try await waitUntil("the prices load") { ShopProduct.all.allSatisfy { store.price($0) != nil } }
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)

        let gems = try XCTUnwrap(ShopProduct.all.first { $0.id == "gems300" })
        for _ in 0..<2 {
            let outcome = await store.buy(gems, in: scene)
            XCTAssertEqual(outcome, .purchased, store.trouble)
        }
        XCTAssertEqual(profile.gems, 600, "Gem packs can be bought again")

        let outcome = await store.buy(ShopProduct.all[0], in: scene)
        XCTAssertEqual(outcome, .purchased)
        XCTAssertEqual(profile.gems, 900)
        XCTAssertTrue(profile.hasNoAds)
        XCTAssertEqual(profile.skin, "fox")

        // A new profile, as after a reinstall.
        profile = Profile()
        let count = await store.refreshOwned()
        XCTAssertEqual(count, 1)
        XCTAssertTrue(profile.has(.skin, "fox") && profile.hasNoAds)
        XCTAssertEqual(profile.gems, 0, "Restoring brings no gems")

        let bundle = try XCTUnwrap(session.allTransactions().first { $0.productIdentifier.hasSuffix("foxfire") })
        try session.refundTransaction(identifier: bundle.identifier)
        try await waitUntil("the refund arrives") { !profile.hasNoAds }
    }

    func testThePretendStoreSellsAndRestores() async throws {
        let store = Store(prefix: "com.example.unknown.", defaults: defaults)
        var profile = Profile()
        store.onDelivery = { profile.deliver($0, transaction: $1, withGems: $2) }
        store.onOwned = { profile.setOwned($0) }
        await store.load()
        XCTAssertTrue(store.isPretend)
        let outcome = await store.buy(ShopProduct.all[1], in: nil)
        XCTAssertEqual(outcome, .purchased)
        XCTAssertEqual(profile.gems, 700)
        profile = Profile()
        let count = try await store.restore()
        XCTAssertEqual(count, 1)
        XCTAssertTrue(profile.has(.aura, "star"))
        XCTAssertEqual(profile.gems, 0)
    }
}
