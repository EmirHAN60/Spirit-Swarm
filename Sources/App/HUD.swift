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
        var hint: Hint?
    }

    @Published private(set) var values = Values()
    /// Goes up with every gate, so the line about the new form shows again.
    @Published private(set) var shifts = 0

    func show(_ swarm: Swarm) {
        let new = Values(
            count: swarm.count, form: swarm.form, level: swarm.level, way: Int(min(1, swarm.y / swarm.arena) * 100),
            energy: Int((swarm.energy * 50).rounded()), isLinked: swarm.isLinked, hint: Hint.find(swarm)
        )
        if new != values { values = new }
        for case .shift in swarm.events { shifts += 1 }
    }
}
