import Foundation

/// The one line of help that fits the moment. Only the first two stages show it.
enum Hint: String, CaseIterable {
    case start, gate, cords, wall, brute, hexer, souls, obelisk, shrine

    private static let stages = 2

    static func find(_ swarm: Swarm) -> Hint? {
        guard swarm.stage.number <= stages, !swarm.isOver else { return nil }
        if swarm.phase == .ritual { return swarm.isShrineOpen ? .shrine : .obelisk }
        let y = swarm.y
        func isAhead(_ place: Double, _ far: Double) -> Bool { place > y && place - y < far }
        if swarm.stage.number == 1, y < 240 { return .start }
        if swarm.cords.contains(where: { !$0.isCut && isAhead($0.y, 230) }) { return .cords }
        if swarm.gates.contains(where: { isAhead($0.y, 230) }) { return .gate }
        if swarm.walls.contains(where: { $0.hp > 0 && isAhead($0.y, 200) }) { return .wall }
        if swarm.enemies.contains(where: { $0.kind == .brute && isAhead($0.y, 190) }) { return .brute }
        if swarm.enemies.contains(where: { $0.kind == .hexer && isAhead($0.y, 300) }) { return .hexer }
        return swarm.souls.count > 4 && swarm.isHeld ? .souls : nil
    }
}
