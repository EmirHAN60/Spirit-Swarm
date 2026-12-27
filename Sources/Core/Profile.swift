import Foundation

/// Everything a player keeps: progress, essence, gems and looks. It stays on this device and needs no connection.
struct Profile: Codable, Equatable {
    enum Slot: String, CaseIterable {
        case skin, aura
    }

    private(set) var essence = 0
    private(set) var gems = 0
    /// Items bought with essence or gems, as `skin.leaf`.
    private(set) var bought: Set<String> = []
    /// Bundles and Remove Ads, as the App Store last reported them.
    private(set) var owned: Set<String> = []
    private(set) var skin = Skin.all[0].id
    private(set) var aura = Aura.all[0].id
    private(set) var levels = UpgradeLevels()
    /// The most stars of each freed shrine, by stage number.
    private(set) var best: [Int: Int] = [:]
    /// Purchases whose gems have arrived, so none pays twice.
    private(set) var delivered: [UInt64] = []

    init() {}

    /// Saves from an older version may lack some values.
    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        essence = max(0, try box.decodeIfPresent(Int.self, forKey: .essence) ?? 0)
        gems = max(0, try box.decodeIfPresent(Int.self, forKey: .gems) ?? 0)
        bought = try box.decodeIfPresent(Set<String>.self, forKey: .bought) ?? []
        owned = try box.decodeIfPresent(Set<String>.self, forKey: .owned) ?? []
        skin = try box.decodeIfPresent(String.self, forKey: .skin) ?? Skin.all[0].id
        aura = try box.decodeIfPresent(String.self, forKey: .aura) ?? Aura.all[0].id
        levels = try box.decodeIfPresent(UpgradeLevels.self, forKey: .levels) ?? UpgradeLevels()
        best = try box.decodeIfPresent([Int: Int].self, forKey: .best) ?? [:]
        delivered = try box.decodeIfPresent([UInt64].self, forKey: .delivered) ?? []
        for upgrade in Upgrade.allCases { levels[upgrade] = min(upgrade.levels, max(0, levels[upgrade])) }
        takeOffWhatIsGone()
    }

    // MARK: Progress

    /// The furthest stage that can be played.
    var unlocked: Int { 1 + max(0, best.keys.max() ?? 0) }

    /// Pays for a broken seal, or for the last path of a run, and returns the essence.
    mutating func finish(stage: Int, isWon: Bool, stars: Int, spirits: Int, share: Double, multiplier: Double = 1) -> Int {
        let isFirst = isWon && best[stage] == nil
        let amount = EssenceReward.amount(stage: stage, isWon: isWon, spirits: spirits, share: share, isFirst: isFirst, multiplier: multiplier)
        if isWon { best[stage] = max(stars, best[stage] ?? 0) }
        essence += amount
        return amount
    }

    mutating func addEssence(_ amount: Int) { essence += max(0, amount) }

    /// The price of the next level, or nil when there is none.
    func cost(_ upgrade: Upgrade) -> Int? {
        levels[upgrade] < upgrade.levels ? upgrade.cost(level: levels[upgrade]) : nil
    }

    mutating func raise(_ upgrade: Upgrade) -> Bool {
        guard let cost = cost(upgrade), essence >= cost else { return false }
        essence -= cost
        levels[upgrade] += 1
        return true
    }

    // MARK: Looks

    var hasNoAds: Bool { ShopProduct.all.contains { $0.removesAds && owned.contains($0.id) } }

    func worn(_ slot: Slot) -> String { slot == .skin ? skin : aura }

    static func price(_ slot: Slot, _ id: String) -> Price? {
        slot == .skin ? Skin.all.first { $0.id == id }?.price : Aura.all.first { $0.id == id }?.price
    }

    /// An item is free, bought in the game, or part of a bundle that was bought.
    func has(_ slot: Slot, _ id: String) -> Bool {
        guard let price = Self.price(slot, id) else { return false }
        return price == .free || bought.contains("\(slot.rawValue).\(id)")
            || ShopProduct.all.contains { owned.contains($0.id) && (slot == .skin ? $0.skin : $0.aura) == id }
    }

    /// Buys the item if it is new, and puts it on. Returns whether there was enough to pay for it.
    mutating func take(_ slot: Slot, _ id: String) -> Bool {
        guard let price = Self.price(slot, id) else { return false }
        if !has(slot, id) {
            switch price {
            case .free: break
            case .essence(let amount):
                guard essence >= amount else { return false }
                essence -= amount
            case .gems(let amount):
                guard gems >= amount else { return false }
                gems -= amount
            }
            bought.insert("\(slot.rawValue).\(id)")
        }
        wear(slot, id)
        return true
    }

    private mutating func wear(_ slot: Slot, _ id: String) {
        guard has(slot, id) else { return }
        if slot == .skin { skin = id } else { aura = id }
    }

    // MARK: Purchases

    /// Hands out what a purchase contains, once for each transaction.
    mutating func deliver(_ product: ShopProduct, transaction: UInt64, withGems: Bool = true) {
        if !product.isConsumable { owned.insert(product.id) }
        guard !delivered.contains(transaction) else { return }
        delivered = Array(delivered.suffix(99)) + [transaction]
        if withGems { gems += product.gems }
        if let skin = product.skin { wear(.skin, skin) }
        if let aura = product.aura { wear(.aura, aura) }
    }

    /// The App Store's own list. After a refund, an item that is no longer owned comes off.
    mutating func setOwned(_ products: Set<String>) {
        owned = products
        takeOffWhatIsGone()
    }

    private mutating func takeOffWhatIsGone() {
        if !has(.skin, skin) { skin = Skin.all[0].id }
        if !has(.aura, aura) { aura = Aura.all[0].id }
    }
}

/// Keeps the profile and the switches on this device.
struct ProfileStore {
    private static let key = "profile", soundKey = "sound.isOff", hapticsKey = "haptics.isOff", hintsKey = "hints.seen"
    var defaults = UserDefaults.standard

    /// Data that cannot be read counts as a new player.
    func load() -> Profile {
        guard let data = defaults.data(forKey: Self.key) else { return Profile() }
        return (try? JSONDecoder().decode(Profile.self, from: data)) ?? Profile()
    }

    func save(_ profile: Profile) {
        guard let data = try? JSONEncoder().encode(profile) else { return }
        defaults.set(data, forKey: Self.key)
    }

    var isSoundOn: Bool {
        get { !defaults.bool(forKey: Self.soundKey) }
        nonmutating set { defaults.set(!newValue, forKey: Self.soundKey) }
    }

    /// Every hint shows only once.
    var seenHints: Set<Hint> {
        get { Set((defaults.stringArray(forKey: Self.hintsKey) ?? []).compactMap(Hint.init)) }
        nonmutating set { defaults.set(newValue.map(\.rawValue).sorted(), forKey: Self.hintsKey) }
    }

    var areHapticsOn: Bool {
        get { !defaults.bool(forKey: Self.hapticsKey) }
        nonmutating set { defaults.set(!newValue, forKey: Self.hapticsKey) }
    }
}
