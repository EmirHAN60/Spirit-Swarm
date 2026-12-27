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
        /// The bar is there only while the link matters: it is in use, it fills up again, or spikes are close.
        var needsLink = false
        /// How many gates the swarm went through. The number jumps at each one.
        var gates = 0
        var isAtShrine = false
        /// What essence is multiplied by. It grows with every broken seal.
        var multiplier = 1.0
        /// What is left of the seal, in two-hundredths.
        var seal = 200
        /// Full seconds until the last charge has failed.
        var seconds = 0
        var isRitual = false
        var isLate: Bool { isAtShrine && Double(seconds) <= GameConfig.Ritual.late }
        /// The clock is about to end the run: the edge of the screen warns, and nothing else is said.
        var isInDanger: Bool { isRitual && isLate }
        var isLast: Bool { Double(seconds) <= GameConfig.Ritual.last }
    }

    @Published private(set) var values = Values()
    /// The short line about a new form, the last charge or the next cycle. `lines` goes up with every one, so it shows again.
    @Published private(set) var line: String?
    @Published private(set) var lines = 0
    /// The words about a form come once, then only the effect speaks.
    private var told: Set<Form> = []
    /// One of the last seconds has just begun.
    private(set) var isTicking = false

    /// The gesture that helps right now. It goes away quickly and never comes twice.
    @Published private(set) var sign: Hint?
    var seen: Set<Hint> = []
    var onSign: (Set<Hint>) -> Void = { _ in }
    /// When the last sign appeared, in the time of the run.
    private var signTime = -10.0

    /// Words and signs of an earlier moment never come back when the numbers are shown again or a run begins.
    func clearMoments() {
        line = nil
        sign = nil
        isTicking = false
    }

    /// For a new run: nothing of the last one is left, not even for its first picture.
    func reset() {
        clearMoments()
        signTime = -10
        values = Values()
    }

    func show(_ swarm: Swarm) {
        let areRootsNear = swarm.cords.contains { !$0.isCut && $0.y > swarm.y && $0.y - swarm.y < 300 }
        let new = Values(
            count: swarm.count, form: swarm.form, level: swarm.level, way: Int(swarm.way * 100),
            energy: Int((swarm.energy * 50).rounded()), isLinked: swarm.isLinked,
            needsLink: areRootsNear || swarm.isLinked || swarm.energy < 0.98 || swarm.phase == .ritual,
            gates: swarm.gates.filter { $0.taken != 0 }.count,
            isAtShrine: swarm.y >= swarm.arena, multiplier: swarm.multiplier,
            seal: Int((max(0, swarm.shrine.hp) / swarm.shrine.maxHP * 200).rounded(.up)), seconds: Int(swarm.timeLeft.rounded(.up)),
            isRitual: swarm.phase == .ritual
        )
        isTicking = new.isInDanger && values.isAtShrine && new.seconds < values.seconds
        if new != values { values = new }
        for event in swarm.events {
            switch event {
            case .shift(let form, _, _, _):
                if told.insert(form).inserted { say(L10n.text("form.\(form.rawValue).how")) }
            case .ritual: say(L10n.text("ritual"))
            case .won: say(L10n.text("stage", swarm.stage.number) + " · " + L10n.stageName(swarm.stage.number))
            case .late, .lost: if let end = swarm.end { say(L10n.text(end.rawValue)) }
            default: break
            }
        }
        showSign(swarm)
    }

    private func say(_ words: String) {
        line = words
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
