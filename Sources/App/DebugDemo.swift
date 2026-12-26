#if DEBUG
import Foundation

/// Debug builds only: plays by itself until a moment and stops there, for pictures.
/// Launch with `-demo link -stage 2`, or with `-screen shop` for a menu.
@MainActor
struct DebugDemo {
    enum Moment: String {
        case start, gate, link, fight, wall, ritual, open, won
    }

    static let shared = DebugDemo()

    private let moment: Moment?
    private let stage: Int
    private let screen: String?

    private init?() {
        let defaults = UserDefaults.standard
        moment = defaults.string(forKey: "demo").flatMap(Moment.init)
        screen = defaults.string(forKey: "screen")
        stage = max(1, defaults.integer(forKey: "stage"))
        if moment == nil, screen == nil { return nil }
    }

    func open(_ model: GameModel) {
        if moment != nil { return model.play(stage) }
        switch screen {
        case "shop": model.showForPicture(.shop)
        case "upgrades": model.showForPicture(.upgrades)
        case "settings": model.showForPicture(.settings)
        case "remind": model.showForPicture(.remind)
        case "revive": model.showForPicture(.revive)
        case "pause": model.showForPicture(.pause)
        default: break
        }
    }

    func isReached(_ swarm: Swarm) -> Bool {
        switch moment {
        case .start: swarm.time > 1
        case .gate: swarm.gates.contains { $0.taken == 0 && $0.y - swarm.y < 90 }
        case .link: swarm.isLinked && swarm.cords.contains(where: \.isCut)
        case .fight: swarm.y > 700 && swarm.enemies.filter { swarm.isWithin($0.x, $0.y, swarm.radius + 60) }.count > 5
        case .wall: swarm.walls.contains { $0.hp > 0 && $0.hp < $0.maxHP * 0.7 }
        case .ritual: swarm.litObelisks == 1 && !swarm.blasts.isEmpty
        case .open: swarm.isShrineOpen && swarm.shrine.hp < swarm.shrine.maxHP * 0.6
        // The run goes on to its result.
        case .won, nil: false
        }
    }
}
#endif
