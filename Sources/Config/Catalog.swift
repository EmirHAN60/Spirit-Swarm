import Foundation

/// What an item costs. Essence is earned by playing. Gems are only bought.
enum Price: Equatable {
    case free
    case essence(Int)
    case gems(Int)
}

/// The shape of the spirits. `ITEMS` in Web/src/game.js holds the same ones. Looks never change the rules.
struct Skin: Identifiable {
    let id: String
    let price: Price

    static let all = [
        Skin(id: "wisp", price: .free),
        Skin(id: "leaf", price: .essence(500)),
        Skin(id: "lantern", price: .essence(1200)),
        Skin(id: "fox", price: .gems(300)),
        Skin(id: "moon", price: .gems(500))
    ]
}

/// The ring of light under the swarm.
struct Aura: Identifiable {
    let id: String
    let price: Price

    static let all = [
        Aura(id: "mist", price: .free),
        Aura(id: "petal", price: .essence(700)),
        Aura(id: "rune", price: .gems(250)),
        Aura(id: "star", price: .gems(400))
    ]
}

/// What is sold for real money. The App Store decides the price; `examplePrice` shows only in the pretend store of debug builds.
struct ShopProduct: Identifiable {
    enum Kind {
        case bundle, removeAds, gems
    }

    let id: String
    let kind: Kind
    let examplePrice: String
    var skin: String?
    var aura: String?
    var gems = 0
    var removesAds = false

    /// Everything but gem packs is bought once and can be restored.
    var isConsumable: Bool { kind == .gems }

    static let all = [
        ShopProduct(id: "foxfire", kind: .bundle, examplePrice: "$4.99", skin: "fox", aura: "rune", gems: 300, removesAds: true),
        ShopProduct(id: "moonlit", kind: .bundle, examplePrice: "$5.99", skin: "moon", aura: "star", gems: 700),
        ShopProduct(id: "noads", kind: .removeAds, examplePrice: "$2.99", removesAds: true),
        ShopProduct(id: "gems300", kind: .gems, examplePrice: "$1.99", gems: 300),
        ShopProduct(id: "gems800", kind: .gems, examplePrice: "$3.99", gems: 800),
        ShopProduct(id: "gems2000", kind: .gems, examplePrice: "$7.99", gems: 2000)
    ]
}

/// Essence for a broken seal, or for the last path of a run. `essenceFor` in Web/src/rules.js counts the same way.
enum EssenceReward {
    static func amount(stage: Int, isWon: Bool, spirits: Int, share: Double, isFirst: Bool, multiplier: Double = 1) -> Int {
        guard isWon else { return Int((4 + 16 * share) * multiplier) }
        return Int(Double(15 + 4 * min(stage, 20) + spirits / 2) * multiplier) + (isFirst ? 40 : 0)
    }
}

/// Ads between runs: at least this many finished runs and seconds after the last ad or the start of the app.
struct AdPace {
    static let runs = 2
    static let seconds = 180.0

    private var runsSince = 0
    private var last: Double

    init(now: Double) { last = now }

    mutating func runEnded() { runsSince += 1 }

    /// Counts for every ad, also for videos the player chose.
    mutating func adShown(at now: Double) {
        runsSince = 0
        last = now
    }

    func isDue(at now: Double) -> Bool { runsSince >= Self.runs && now - last >= Self.seconds }
}
