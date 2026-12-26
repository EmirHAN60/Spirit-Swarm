import SpriteKit

/// The bridge with its railing, and the trees that rise out of the mist beside it.
extension WorldNode {
    /// The railing stands here, outside the lane.
    private static let rail = 164.0

    /// The bridge in strips: short ones close by, so its edges run smoothly.
    func drawBridge() {
        let first = Int(((camera.y - 140) / 32).rounded(.down)) * 32
        for block in stride(from: first, through: first + 1472, by: 32) {
            let far = Double(block) - camera.y, step = far < 260 ? 8 : far < 620 ? 16 : 32, clear = camera.clear(Double(block))
            for y in stride(from: block, to: block + 32, by: step) {
                let low = camera.see(0, Double(y)), high = camera.see(0, Double(y + step))
                let sprite = solids.next(art.bridgeStrip(at: ((y % 256) + 256) % 256, length: step))
                sprite.anchorPoint = CGPoint(x: 0.5, y: 0)
                sprite.size = CGSize(width: 170 * (low.scale + high.scale), height: high.point.y - low.point.y + 0.7)
                sprite.position = low.point
                sprite.alpha = clear
                sprite.zPosition = Level.ground
            }
        }
    }

    func drawTrees() {
        let first = Int(((camera.y - 140) / 74).rounded(.down))
        for index in first..<(first + 21) {
            for side in [-1, 1] {
                let pick = Backdrop.number(index, side + 2), out = Backdrop.number(index, side + 9)
                let x = Double(side) * (262 + out * 74), y = Double(index) * 74 + out * 36
                stand(pick < 0.45 ? "cherry" : "pine", x, y, size: 1.05 + pick * 0.8, lift: -34, flip: side < 0)
            }
        }
    }

    /// Posts, rails and paper lanterns along both sides.
    func drawRailing() {
        let gap = 72.0, first = Int(((camera.y - 140) / gap).rounded(.down))
        for index in first..<(first + 17) {
            let y = Double(index) * gap, scale = (camera.see(0, y).scale + camera.see(0, y + gap).scale) / 2
            let clear = Double(camera.clear(y)), z = camera.depth(y)
            for side in [-1.0, 1] {
                let x = side * Self.rail
                for (up, wide) in [(CGFloat(17), CGFloat(5)), (34, 7)] {
                    line("rail", from: spot(x, y, up: up), to: spot(x, y + gap, up: up), wide: wide * scale, alpha: clear, z: z - 0.02, isLight: false)
                }
                stand("post", x, y)
                guard index % 3 == 0 else { continue }
                let sway = sin(time * 1.4 + Double(index)) * 2
                stand("lantern", x - side + sway * 0.4, y, size: 0.92, lift: 58, over: 0.02)
                let flicker = 0.3 + 0.05 * sin(time * 5 + Double(index) * 2)
                lay("glow", side * 128, y - 8, size: 150, color: Theme.lantern, alpha: flicker, isLight: true)
            }
        }
    }
}
