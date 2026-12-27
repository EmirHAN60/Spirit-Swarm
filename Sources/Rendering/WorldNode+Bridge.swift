import SpriteKit

/// The bridge with its railing.
extension WorldNode {
    /// The railing stands here, outside the lane.
    nonisolated static let rail = 164.0

    /// The floor in two layers of pooled sprites: the stones of bridge.png, which scroll with the path, and their dark edge.
    func drawBridge() {
        camera.eachStrip { y, length in
            let low = camera.see(0, Double(y)), high = camera.see(0, Double(y + length)), clear = camera.clearFloor(Double(y))
            let wide = 170 * (low.scale + high.scale), tall = high.point.y - low.point.y
            let floor = solids.next(art.bridgeStrip(at: y, length: length, pixels: wide * 3))
            floor.anchorPoint = CGPoint(x: 0.5, y: 0)
            floor.size = CGSize(width: wide, height: tall + 0.7)
            floor.position = low.point
            floor.alpha = clear
            floor.zPosition = Level.ground
            // The edge is see-through, so its strips must not overlap.
            let edge = solids.next(art.texture("bridgeedge"))
            edge.anchorPoint = CGPoint(x: 0.5, y: 0)
            edge.size = CGSize(width: wide, height: tall)
            edge.position = low.point
            edge.alpha = clear
            edge.zPosition = Level.ground + 0.01
        }
    }

    /// Wind along both railings. It shows only at high speed and runs faster than the floor, so a fight is calm and the way to it is not.
    func drawStreaks() {
        let rush = min(1, max(0, (haste - 120) / 90))
        guard rush > 0, !effects.isCalm else { return }
        for index in 0..<16 {
            let turn = camera.y * 0.0022 + Backdrop.number(index, 101), loop = turn - turn.rounded(.down)
            let far = camera.y + 760 * (1 - loop) - 150, side = index % 2 == 0 ? -1.0 : 1
            let x = side * (Self.rail - 12 + Backdrop.number(index, 102) * 46), up = CGFloat(4 + Backdrop.number(index, 103) * 58)
            let long = 110 + Backdrop.number(index, 104) * 90
            line(
                "tether", from: spot(x, far, up: up), to: spot(x, far + long, up: up), wide: 11 * camera.see(x, far).scale,
                color: .white, alpha: rush * 0.8 * sin(loop * .pi), z: Level.mist + 1
            )
        }
    }

    /// Close to a shrine the railing is of stone.
    private func isNearShrine(_ y: Double, _ swarm: Swarm) -> Bool {
        if y > swarm.arena - 260, y < swarm.shrine.y + 200 { return true }
        guard let passed = swarm.passed else { return false }
        return y > passed.sealY - 460 && y < passed.shrineY + 200
    }

    /// Posts, railing and paper lanterns along both sides. Far away only every third post is left, the one with the lantern.
    func drawRailing(_ swarm: Swarm) {
        let gap = 72.0
        for index in Int(((camera.y - 140) / gap).rounded(.down))..<Int(((camera.y + camera.end) / gap).rounded(.up)) {
            let y = Double(index) * gap, far = y - camera.y, isMain = index % 3 == 0, isFar = far > 1500
            if isFar && !isMain { continue }
            let next = y + (isFar || (isMain && far + 2 * gap > 1500) ? gap * 3 : gap)
            let scale = (camera.see(0, y).scale + camera.see(0, next).scale) / 2, clear = camera.clearFloor(y), z = camera.depth(y)
            let isStone = isNearShrine(y, swarm)
            // Elsewhere a piece is broken now and then.
            let isBroken = !isFar && Backdrop.number(index, 111) > 0.86
            for side in [-1.0, 1] {
                // The board covers the edge of the floor.
                let edge = side * (Self.rail + 2)
                line(
                    isStone ? "beam-stone" : "beam", from: spot(edge, y, up: 0), to: spot(edge, next, up: 0), wide: 20 * scale,
                    alpha: Double(clear), z: z - 0.03, isLight: false
                )
                panel(isStone ? "panel-stone" : isBroken ? "panel-broken" : "panel", x: side * (Self.rail + 6), from: y, to: next, clear: clear, z: z - 0.02)
                if isMain {
                    // The lantern hangs over the bridge, so the middle of the picture is not the post.
                    stand(
                        isStone ? "post-stone" : "lantern", side * (Self.rail + 4 - (isStone ? 0 : 5)), y, size: 0.9, flip: side > 0, clear: clear
                    )
                    let flicker = 0.3 + 0.05 * sin(time * 5 + Double(index) * 2)
                    lay("glow", side * 128, y - 8, size: 150, color: Theme.lantern, alpha: flicker, isLight: true, clear: clear)
                } else if !isStone {
                    stand("post", side * (Self.rail + 4), y, size: 0.9, alpha: min(1, max(0, (1500 - far) / 400)), flip: side > 0, clear: clear)
                }
            }
        }
    }
}

/// SpriteKit can turn and stretch a sprite, but not slant it. A stretch between two turns gives the same picture.
struct Slant {
    /// First the sprite turns, then its frame stretches it, then the frame turns.
    let inner, wide, high, outer: CGFloat

    /// `across` is where one unit to the right ends up. One unit up stays upright and becomes `up` units long.
    init(across: CGVector, up: CGFloat) {
        let same = (across.dx + up) / 2, other = (across.dx - up) / 2, half = across.dy / 2
        let sum = hypot(same, half), rest = hypot(other, half)
        let first = atan2(half, other), second = atan2(half, same)
        wide = sum + rest
        high = sum - rest
        inner = (second - first) / 2
        outer = (second + first) / 2
    }
}
