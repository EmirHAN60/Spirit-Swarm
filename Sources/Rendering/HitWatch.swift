import Foundation

/// Compares the strength of everything with the last frame: what was hit lights up, and its losses are added up to one number.
/// Only a few numbers appear, and none while a gate or the seal matters more.
struct HitWatch {
    struct Number {
        enum Kind {
            case damage, won, lost
        }

        let kind: Kind
        let amount: Int
        let x, y: Double
    }

    private struct Mark {
        var hp: Double
        var sum = 0.0
        /// Until the next number.
        var wait = 0.0
        /// Until it may light up again.
        var rest = 0.0
        var glow = 0.0
    }

    static let seal = -1000
    static func wall(_ index: Int) -> Int { -1 - index }

    private var marks: [Int: Mark] = [:]
    private var won = 0, lost = 0, wait = 0.0

    /// How brightly the enemy with this ID, a wall or the seal lights up, from 0 to 1.
    func glow(_ key: Int) -> Double { marks[key]?.glow ?? 0 }

    /// What belongs to an earlier moment is not told any more. After a broken seal nothing of the old path is left.
    mutating func clear(isAll: Bool) {
        won = 0
        lost = 0
        wait = 0.4
        if isAll { marks = [:] }
    }

    mutating func note(_ events: [SwarmEvent]) {
        for event in events {
            if case .born = event { won += 1 }
            if case .fade = event { lost += 1 }
        }
    }

    /// Offers the numbers that should pop up now. `show` tells whether there was room for one, otherwise it goes on growing.
    mutating func look(at swarm: Swarm, dt: Double, show: (Number) -> Bool) {
        // A gate that is close or the seal, which has its own bar, matters more than the damage of single blows.
        let isQuiet = swarm.phase != .path || swarm.gates.contains { $0.taken == 0 && $0.y > swarm.y && $0.y - swarm.y < 200 }
        var now: [Int: Mark] = [:]
        func check(_ key: Int, hp: Double, x: Double, y: Double, isBig: Bool) {
            var mark = marks[key] ?? Mark(hp: hp)
            if hp < mark.hp {
                mark.sum += mark.hp - hp
                if mark.rest <= 0 {
                    mark.glow = 1
                    mark.rest = 0.2
                }
            }
            mark.hp = hp
            mark.wait -= dt
            mark.rest -= dt
            mark.glow = max(0, mark.glow - dt * 9)
            if isQuiet { mark.sum = 0 }
            if isBig, mark.wait <= 0, mark.sum >= 5, show(Number(kind: .damage, amount: Int(mark.sum.rounded()), x: x, y: y)) {
                mark.sum = 0
                mark.wait = 0.7
            }
            now[key] = mark
        }
        for enemy in swarm.enemies { check(enemy.id, hp: enemy.hp, x: enemy.x, y: enemy.y + 40, isBig: enemy.kind != .imp) }
        for (index, wall) in swarm.walls.enumerated() where wall.hp > 0 {
            check(Self.wall(index), hp: wall.hp, x: swarm.x, y: wall.y + 30, isBig: true)
        }
        if swarm.phase == .ritual { check(Self.seal, hp: swarm.shrine.hp, x: swarm.x, y: swarm.sealY + 10, isBig: true) }
        marks = now
        wait -= dt
        guard wait <= 0, won + lost > 0 else { return }
        // Won and lost spirits are one number beside the swarm: what changed in the end.
        let change = won - lost, side = swarm.x > 0 ? -1.0 : 1
        let number = Number(kind: change > 0 ? .won : .lost, amount: abs(change), x: swarm.x + side * (swarm.radius + 22), y: swarm.y - 10)
        guard change == 0 || show(number) else { return }
        won = 0
        lost = 0
        wait = 0.7
    }
}
