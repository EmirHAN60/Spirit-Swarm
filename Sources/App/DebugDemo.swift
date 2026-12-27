#if DEBUG
import Foundation

/// Debug builds only: plays by itself until a moment and stops there, for pictures.
/// Launch with `-demo link -stage 2`, or with `-screen shop` for a menu.
@MainActor
struct DebugDemo {
    enum Moment: String {
        case start, gate, link, fight, wall, ritual, open, won
        /// The great attacks of the four forms.
        case gust, burst, pulse, zap
        /// Right behind a broken seal, and before a gate that has its price.
        case next, risk
        /// Right after the first gate.
        case answer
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
        case .ritual: swarm.phase == .ritual && swarm.isLinked && swarm.sealBroken > 0.15
        case .open: swarm.cracks == 2 && swarm.enemies.count > 1
        case .answer: swarm.gates.contains { $0.taken != 0 && swarm.y - $0.y > 1 } && swarm.rush < 0.12
        case .gust: swarm.gusts.contains { $0.y - swarm.y > swarm.radius + 60 } && swarm.enemies.filter(\.isAwake).count > 5
        case .burst: swarm.fires.contains { $0.left > 1.45 && $0.y - swarm.y > 40 } && swarm.enemies.filter(\.isAwake).count > 4
        case .pulse: swarm.form == .earth && swarm.powerIn > 3.2 && swarm.powerIn < 3.27
        case .zap: swarm.enemies.filter { $0.held > 0.5 }.count > 2
        case .next: swarm.phase == .burst && swarm.burstLeft < 0.75
        case .risk: swarm.gates.contains { $0.risk != 0 && $0.taken == 0 && $0.y - swarm.y < 150 }
        // The run goes on to its result.
        case .won, nil: false
        }
    }

    /// The run for the picture of a result ends soon after its first seal.
    func isOver(_ swarm: Swarm) -> Bool { moment == .won && swarm.phase == .path && !swarm.broken.isEmpty && swarm.way > 0.05 }
}
#endif
