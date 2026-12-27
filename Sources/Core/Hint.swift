import Foundation

/// A gesture that helps at this moment. Each one is shown once as a sign without words.
enum Hint: String, CaseIterable {
    case start, cords, brute, hexer, souls, seal, strike

    enum Gesture {
        case drag, hold, release
    }

    var gesture: Gesture {
        switch self {
        case .start, .brute, .hexer, .strike: .drag
        case .cords, .seal: .hold
        case .souls: .release
        }
    }

    static func find(_ swarm: Swarm) -> Hint? {
        guard !swarm.isOver else { return nil }
        if swarm.phase == .ritual {
            if !swarm.blasts.isEmpty { return .strike }
            return swarm.y > swarm.sealY - 110 && swarm.energy > 0.5 ? .seal : nil
        }
        if swarm.y < 240, swarm.broken.isEmpty { return .start }
        if swarm.cords.contains(where: { !$0.isCut && $0.y > swarm.y && $0.y - swarm.y < 230 }) { return .cords }
        if let blast = swarm.blasts.first {
            return swarm.enemies.contains { $0.id == blast.caster && $0.kind == .brute } ? .brute : .hexer
        }
        return swarm.souls.count > 4 && swarm.isHeld ? .souls : nil
    }
}
