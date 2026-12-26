import Foundation

/// Compares the strength of everything with the last frame: what was hit lights up, and its losses are added up to one number.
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

    static let shrine = -1000
    static func wall(_ index: Int) -> Int { -1 - index }

    private var marks: [Int: Mark] = [:]
    private var won = 0, lost = 0, wait = 0.0

    /// How brightly the enemy with this ID, a wall or the shrine lights up, from 0 to 1.
    func glow(_ key: Int) -> Double { marks[key]?.glow ?? 0 }

    mutating func note(_ events: [SwarmEvent]) {
        for event in events {
            if case .born = event { won += 1 }
            if case .fade = event { lost += 1 }
        }
    }

    /// The numbers that should pop up now.
    mutating func look(at swarm: Swarm, dt: Double) -> [Number] {
        var numbers: [Number] = [], now: [Int: Mark] = [:]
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
            if isBig, mark.wait <= 0, mark.sum >= 1 {
                numbers.append(Number(kind: .damage, amount: Int(mark.sum.rounded()), x: x + sin(swarm.time * 9) * 20, y: y))
                mark.sum = 0
                mark.wait = 0.32
            }
            now[key] = mark
        }
        for enemy in swarm.enemies { check(enemy.id, hp: enemy.hp, x: enemy.x, y: enemy.y + 40, isBig: enemy.kind != .imp) }
        for (index, wall) in swarm.walls.enumerated() where wall.hp > 0 {
            check(Self.wall(index), hp: wall.hp, x: swarm.x, y: wall.y + 30, isBig: true)
        }
        if swarm.phase == .ritual { check(Self.shrine, hp: swarm.shrine.hp, x: 0, y: swarm.shrine.y + 20, isBig: true) }
        marks = now
        wait -= dt
        if wait <= 0, won + lost > 0 {
            let y = swarm.y + swarm.radius * 0.6
            if won > 0 { numbers.append(Number(kind: .won, amount: won, x: swarm.x + 34, y: y)) }
            if lost > 0 { numbers.append(Number(kind: .lost, amount: lost, x: swarm.x - 34, y: y)) }
            won = 0
            lost = 0
            wait = 0.4
        }
        return numbers
    }
}
