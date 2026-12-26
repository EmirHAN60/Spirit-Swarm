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
    }

    @Published private(set) var values = Values()
    /// Goes up with every gate, so the line about the new form shows again.
    @Published private(set) var shifts = 0

    /// The gesture that helps right now. It goes away quickly and never comes twice.
    @Published private(set) var sign: Hint?
    var seen: Set<Hint> = []
    var onSign: (Set<Hint>) -> Void = { _ in }
    /// When the last sign appeared, in the time of the run.
    private var signTime = -10.0

    func show(_ swarm: Swarm) {
        let new = Values(
            count: swarm.count, form: swarm.form, level: swarm.level, way: Int(min(1, swarm.y / swarm.arena) * 100),
            energy: Int((swarm.energy * 50).rounded()), isLinked: swarm.isLinked
        )
        if new != values { values = new }
        for case .shift in swarm.events { shifts += 1 }
        showSign(swarm)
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
