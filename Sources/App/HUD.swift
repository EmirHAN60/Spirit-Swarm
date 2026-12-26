import Combine

/// The numbers over a run. It is apart from `GameModel`, so a change here does not draw the menus again.
@MainActor
final class HUD: ObservableObject {
    struct Values: Equatable {
        var count = 0
        var form: Form?
        var level = 0
        /// How far the swarm is on the path, in hundredths.
        var way = 0
        /// The strength left for the link, in fiftieths.
        var energy = 50
        var isLinked = false
        var isAtShrine = false
        /// What is left of the seal, in two-hundredths.
        var seal = 200
        /// Full seconds until the last charge has failed.
        var seconds = 0
        var isLate: Bool { isAtShrine && seconds <= 8 }
    }

    @Published private(set) var values = Values()
    /// The key of the short line about a new form or the last charge. `lines` goes up with every one, so it shows again.
    @Published private(set) var line: String?
    @Published private(set) var lines = 0
    /// One of the last seconds has just begun.
    private(set) var isTicking = false

    /// The gesture that helps right now. It goes away quickly and never comes twice.
    @Published private(set) var sign: Hint?
    var seen: Set<Hint> = []
    var onSign: (Set<Hint>) -> Void = { _ in }
    /// When the last sign appeared, in the time of the run.
    private var signTime = -10.0

    func show(_ swarm: Swarm) {
        let new = Values(
            count: swarm.count, form: swarm.form, level: swarm.level, way: Int(min(1, swarm.y / swarm.arena) * 100),
            energy: Int((swarm.energy * 50).rounded()), isLinked: swarm.isLinked,
            isAtShrine: swarm.phase != .path && swarm.y >= swarm.arena,
            seal: Int((max(0, swarm.shrine.hp) / swarm.shrine.maxHP * 200).rounded(.up)), seconds: Int(swarm.timeLeft.rounded(.up))
        )
        isTicking = swarm.phase == .ritual && new.isLate && values.isAtShrine && new.seconds < values.seconds
        if new != values { values = new }
        if swarm.time == 0 { line = nil }
        for event in swarm.events {
            switch event {
            case .shift(let form, _, _, _): say("form.\(form.rawValue).how")
            case .ritual: say("ritual")
            default: break
            }
        }
        showSign(swarm)
    }

    private func say(_ key: String) {
        line = key
        lines += 1
    }

    private func showSign(_ swarm: Swarm) {
        // The clock starts again with each run.
        if swarm.time < signTime { signTime = -10 }
        let age = swarm.time - signTime
        if sign != nil, age > 2 || swarm.time == 0 { sign = nil }
        guard age > 2.6, let hint = Hint.find(swarm), !seen.contains(hint) else { return }
        seen.insert(hint)
        onSign(seen)
        sign = hint
        signTime = swarm.time
    }
}
