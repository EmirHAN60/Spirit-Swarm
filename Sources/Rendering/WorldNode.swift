import SpriteKit

/// Draws a swarm and its path with pooled sprites. `View` in Web/src/view.js draws the same.
@MainActor
final class WorldNode: SKNode {
    private enum Level {
        static let ground: CGFloat = -10
        static let flat: CGFloat = 20
        static let light: CGFloat = 400
        static let word: CGFloat = 500
        static let mist: CGFloat = 600
    }

    private(set) var camera = PathCamera()
    var skin = Skin.all[0].id
    var aura = Aura.all[0].id

    private let art: Art
    /// Everything that shakes.
    private let stage: SKNode
    private let solids: SpritePool
    private let lights: SpritePool
    private let rings: RingPool
    private let ground = SKSpriteNode(texture: Art.gradient(Theme.groundColors, stops: [0, 0.3, 1]))
    private let mist = SKSpriteNode(texture: Art.gradient(Theme.mistColors, stops: [0, 0.35, 1]))
    private var words: [(label: SKLabelNode, x: Double, y: Double, age: Double)] = []
    private var effects = Effects()
    private var time = 0.0
    private var linkGlow = 0.0
    private var isNew = true

    init(art: Art) {
        self.art = art
        let stage = SKNode()
        self.stage = stage
        solids = SpritePool(parent: stage, reserve: 300)
        lights = SpritePool(parent: stage, blend: .add, reserve: 120)
        rings = RingPool(parent: stage)
        super.init()
        ground.zPosition = Level.ground - 5
        mist.zPosition = Level.mist
        ground.anchorPoint = .zero
        mist.anchorPoint = CGPoint(x: 0, y: 1)
        addChild(ground)
        addChild(stage)
        addChild(mist)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Created in code") }

    func fit(_ size: CGSize, bottom: CGFloat) {
        camera.fit(size, bottom: bottom)
        ground.size = size
        mist.size = CGSize(width: size.width, height: size.height * 0.42)
        mist.position = CGPoint(x: 0, y: size.height)
    }

    /// For a new run.
    func reset() {
        effects = Effects()
        for word in words { word.label.removeFromParent() }
        words = []
        linkGlow = 0
        isNew = true
    }

    func note(_ swarm: Swarm) {
        effects.note(swarm.events, form: swarm.form)
        for case .shift(let form, let x, let y, let added) in swarm.events where added > 0 {
            say("+\(added)", x: x, y: y + 30, color: Theme.tint(form))
        }
    }

    // MARK: One frame

    func draw(_ swarm: Swarm, dt: Double) {
        time += dt
        camera.aim(at: swarm, dt: dt, isNew: isNew)
        isNew = false
        stage.position = CGPoint(x: sin(time * 71) * effects.shake * 4, y: cos(time * 83) * effects.shake * 3)
        drawPath()
        drawForest()
        drawRings(swarm)
        drawObstacles(swarm)
        drawEnemies(swarm)
        drawRitual(swarm)
        drawSpirits(swarm)
        drawLink(swarm, dt: dt)
        drawSouls(swarm)
        drawFlashes()
        effects.age(dt)
        moveWords(dt)
        solids.finish()
        lights.finish()
        rings.finish()
    }

    /// A picture that stands on the path, with its feet at the given place.
    @discardableResult
    private func stand(
        _ name: String, _ x: Double, _ y: Double, size: CGFloat = 1, alpha: CGFloat = 1, lift: CGFloat = 0, flip: Bool = false, over: CGFloat = 0
    ) -> SKSpriteNode? {
        guard camera.shows(y) else { return nil }
        let seen = camera.see(x, y), scale = seen.scale * size, texture = art.texture(name)
        let full = texture.size()
        let sprite = solids.next(texture)
        sprite.anchorPoint = CGPoint(x: 0.5, y: Art.foot(name))
        sprite.size = CGSize(width: full.width * scale, height: full.height * scale)
        sprite.position = CGPoint(x: seen.point.x, y: seen.point.y + lift * scale)
        sprite.xScale = flip ? -abs(sprite.xScale) : abs(sprite.xScale)
        sprite.alpha = alpha
        sprite.zPosition = camera.depth(y) + over
        return sprite
    }

    /// A white picture that lies on the path in the given color.
    private func lay(
        _ name: String, _ x: Double, _ y: Double, size: CGFloat, color: UIColor? = nil, alpha: CGFloat = 1, turn: CGFloat = 0, z: CGFloat = 0
    ) {
        guard camera.shows(y) else { return }
        let seen = camera.see(x, y), ring = rings.next(art.texture(name))
        ring.frame.position = seen.point
        ring.frame.xScale = seen.scale
        ring.frame.yScale = seen.scale * 0.62
        ring.frame.zPosition = Level.flat + z
        ring.sprite.size = CGSize(width: size, height: size)
        ring.sprite.zRotation = -turn
        ring.sprite.color = color ?? .white
        ring.sprite.colorBlendFactor = color == nil ? 0 : 1
        ring.sprite.alpha = alpha
    }

    private func bar(_ x: Double, _ y: Double, up: CGFloat, width: CGFloat, share: CGFloat) {
        guard camera.shows(y) else { return }
        let seen = camera.see(x, y), wide = width * seen.scale, top = seen.point.y + up * seen.scale
        let back = solids.next(nil), front = solids.next(nil)
        back.color = Theme.night
        back.size = CGSize(width: wide + 4, height: 9)
        front.color = Theme.lime
        front.size = CGSize(width: wide * min(1, max(0, share)), height: 5)
        for (sprite, z) in [(back, 390.0), (front, 391.0)] {
            sprite.anchorPoint = CGPoint(x: 0, y: 0.5)
            sprite.alpha = 1
            sprite.zPosition = z
        }
        back.position = CGPoint(x: seen.point.x - wide / 2 - 2, y: top)
        front.position = CGPoint(x: seen.point.x - wide / 2, y: top)
    }

    // MARK: Ground

    private func drawPath() {
        let row = 64.0, first = Int(((camera.y - 140) / row).rounded(.down))
        for index in first...(first + 24) {
            let low = camera.see(0, Double(index) * row), high = camera.see(0, Double(index + 1) * row)
            let sprite = solids.next(art.texture(index & 1 == 0 ? "path0" : "path1"))
            sprite.anchorPoint = CGPoint(x: 0.5, y: 0)
            sprite.size = CGSize(width: 340 * (low.scale + high.scale) / 2, height: high.point.y - low.point.y + 0.7)
            sprite.position = low.point
            sprite.alpha = 1
            sprite.zPosition = Level.ground
        }
    }

    private func drawForest() {
        let first = Int(((camera.y - 140) / 58).rounded(.down))
        for index in first..<(first + 27) {
            for side in [-1, 1] {
                let pick = Self.placeNumber(index, side + 2), out = Self.placeNumber(index, side + 9)
                let name = pick < 0.34 ? "tree0" : pick < 0.62 ? "tree1" : pick < 0.74 ? "stone" : pick < 0.86 ? "mushrooms" : "fern"
                let isTree = pick < 0.62
                let x = Double(side) * (isTree ? 218 + out * 50 : 184 + out * 16)
                stand(name, x, Double(index) * 58 + out * 30, size: isTree ? 1.15 + pick : 1, flip: side < 0)
            }
        }
    }

    /// A number from 0 to 1 that always belongs to the same place in the forest.
    private static func placeNumber(_ index: Int, _ salt: Int) -> Double {
        let value = UInt32(truncatingIfNeeded: index * 73 + salt * 151 + 7) &* 2_654_435_761
        return Double((value ^ (value >> 15)) % 1000) / 1000
    }

    private func drawRings(_ swarm: Swarm) {
        if swarm.count > 0 {
            let speed = swarm.isLinked ? 1.6 : 0.3
            lay(
                "aura-" + aura, swarm.x, swarm.y, size: (swarm.radius + 12) * 2.1, color: Theme.tint(swarm.form),
                alpha: swarm.isLinked ? 1 : 0.55, turn: time * speed, z: 3
            )
        }
        if swarm.y > swarm.arena - 1300 {
            for obelisk in swarm.obelisks {
                let size = GameConfig.Ritual.circle * 2.15, color = Theme.tint(obelisk.form)
                lay("circle", obelisk.x, obelisk.y, size: size, color: color, alpha: obelisk.isLit ? 0.3 : 0.8, turn: time * 0.3)
                if obelisk.charge > 0, !obelisk.isLit {
                    let full = size * (obelisk.charge / GameConfig.Ritual.need).squareRoot()
                    lay("fill", obelisk.x, obelisk.y, size: full, color: color, alpha: 0.5, z: 1)
                }
            }
        }
        for blast in swarm.blasts {
            let size = blast.radius * 2.15, share = 1 - blast.left / blast.warn
            lay("target", blast.x, blast.y, size: size, alpha: 0.95, turn: time, z: 6)
            lay("fill", blast.x, blast.y, size: size * share, color: Theme.lime, alpha: 0.42, z: 7)
        }
    }

    // MARK: What stands on the path

    private func drawObstacles(_ swarm: Swarm) {
        for cord in swarm.cords { stand(cord.isCut ? "cordcut" : "cord", 0, cord.y)?.zPosition = Level.flat + 2 }
        for gate in swarm.gates {
            for (side, form) in [(-1, gate.left), (1, gate.right)] {
                let alpha = gate.taken == 0 ? 1 : gate.taken == side ? 0.25 : 0.5
                stand("gate-" + form.rawValue, Double(side) * 76, gate.y, alpha: alpha)
            }
        }
        for wall in swarm.walls {
            let isUp = wall.hp > 0
            stand(isUp ? "wall" : "wallbroken", 0, wall.y, alpha: isUp ? 1 : 0.3)
            if isUp, wall.hp < wall.maxHP { bar(0, wall.y, up: 84, width: 120, share: wall.hp / wall.maxHP) }
        }
    }

    private func drawEnemies(_ swarm: Swarm) {
        for enemy in swarm.enemies where camera.shows(enemy.y) {
            let isImp = enemy.kind == .imp
            let phase = time * (isImp ? 9 : 2.5) + Double(enemy.id) * 1.7
            let lift: Double
            switch enemy.kind {
            case .imp: lift = abs(sin(phase)) * 7
            case .hexer: lift = 8 + sin(phase) * 4
            case .brute: lift = enemy.warn > 0 ? 10 : 0
            }
            let size = art.texture(enemy.kind.rawValue).size()
            lay("shadow", enemy.x, enemy.y, size: size.width, alpha: 0.8, z: 2)
            stand(enemy.kind.rawValue, enemy.x, enemy.y, lift: lift, flip: enemy.x <= swarm.x)
            if !isImp, enemy.hp < enemy.maxHP {
                bar(enemy.x, enemy.y, up: size.height * 0.95, width: size.width * 0.6, share: enemy.hp / enemy.maxHP)
            }
        }
    }

    private func drawRitual(_ swarm: Swarm) {
        guard swarm.y > swarm.arena - 1400 else { return }
        for obelisk in swarm.obelisks {
            stand("obelisk-" + obelisk.form.rawValue + (obelisk.isLit ? "-lit" : ""), obelisk.x, obelisk.y + 8, size: 0.95)
        }
        let shrine = swarm.shrine, isWon = swarm.phase == .won, left = swarm.obelisks.count - swarm.litObelisks
        stand(isWon ? "shrinebroken" : "shrine", 0, shrine.y, size: 1.1)
        guard !isWon else { return }
        if left > 0 {
            stand("shield", 0, shrine.y, size: 1.1 + sin(time * 2) * 0.012, alpha: 0.35 + CGFloat(left) * 0.21, over: 0.1)
        } else {
            bar(0, shrine.y, up: 210, width: 150, share: shrine.hp / shrine.maxHP)
        }
    }

    private func drawSpirits(_ swarm: Swarm) {
        let name = "spirit-\(skin)-\(swarm.form?.rawValue ?? "none")"
        let alpha: CGFloat = swarm.calm > 0 && sin(time * 24) > 0.3 ? 0.4 : 1
        for spirit in swarm.spirits {
            let lift = 4 + sin(time * 5 + Double(spirit.id) * 2.1) * 3
            stand(name, spirit.x, spirit.y, alpha: alpha, lift: lift)
            if spirit.armor > 0 {
                stand(spirit.armor > 1 ? "armor2" : "armor1", spirit.x, spirit.y, alpha: 0.9, lift: 13 + lift, over: 0.05)
            }
        }
    }

    // MARK: Light

    /// A glowing line between two places, a little above the ground.
    private func connect(_ name: String, _ from: (Double, Double), _ to: (Double, Double), width: CGFloat, color: UIColor, alpha: CGFloat) {
        let start = camera.see(from.0, from.1), end = camera.see(to.0, to.1)
        let startY = start.point.y + 13 * start.scale, endY = end.point.y + 13 * end.scale
        let dx = end.point.x - start.point.x, dy = endY - startY
        let sprite = lights.next(art.texture(name))
        sprite.anchorPoint = CGPoint(x: 0, y: 0.5)
        sprite.size = CGSize(width: (dx * dx + dy * dy).squareRoot(), height: width * start.scale)
        sprite.position = CGPoint(x: start.point.x, y: startY)
        sprite.zRotation = atan2(dy, dx)
        sprite.color = color
        sprite.colorBlendFactor = 1
        sprite.alpha = alpha
        sprite.zPosition = Level.light
    }

    private func glow(_ name: String, _ x: Double, _ y: Double, size: CGFloat, color: UIColor, alpha: CGFloat) {
        guard camera.shows(y) else { return }
        let seen = camera.see(x, y), sprite = lights.next(art.texture(name))
        sprite.size = CGSize(width: size * seen.scale, height: size * seen.scale)
        sprite.position = CGPoint(x: seen.point.x, y: seen.point.y + 12 * seen.scale)
        sprite.color = color
        sprite.colorBlendFactor = 1
        sprite.alpha = alpha
        sprite.zPosition = Level.light + 1
    }

    /// Neighbours in the golden spiral are 5 and 8 places apart.
    private func drawLink(_ swarm: Swarm, dt: Double) {
        linkGlow = min(1, max(0, linkGlow + (swarm.isLinked ? 8 : -6) * dt))
        guard linkGlow > 0 else { return }
        let color = Theme.tint(swarm.form), spirits = swarm.spirits
        for index in spirits.indices {
            let alpha = linkGlow * (0.45 + 0.4 * sin(time * 20 + Double(index)))
            for step in [5, 8] where index + step < spirits.count {
                let other = spirits[index + step]
                connect("thread", (spirits[index].x, spirits[index].y), (other.x, other.y), width: 7, color: color, alpha: alpha)
            }
        }
    }

    private func drawSouls(_ swarm: Swarm) {
        for soul in swarm.souls {
            let alpha = min(1, GameConfig.Soul.life - soul.age)
            glow("soul", soul.x, soul.y + 3 * sin(time * 6 + Double(soul.id)), size: 26, color: Theme.soul, alpha: alpha)
        }
    }

    private func drawFlashes() {
        for flash in effects.flashes {
            let share = flash.share, left = 1 - share
            switch flash.kind {
            case .slash:
                connect("slash", (flash.x, flash.y), (flash.toX, flash.toY), width: 5, color: flash.color, alpha: left)
            case .bolt:
                connect("thread", (flash.x, flash.y), (flash.toX, flash.toY), width: 9, color: flash.color, alpha: left)
            case .pop:
                glow("glow", flash.x, flash.y, size: flash.size * (0.5 + share), color: flash.color, alpha: left * 0.9)
            case .ring:
                lay("circle", flash.x, flash.y, size: flash.size * (0.2 + 0.8 * share), color: flash.color, alpha: left, z: 8)
            }
        }
    }

    // MARK: Words

    private func say(_ text: String, x: Double, y: Double, color: UIColor) {
        let base = UIFont.systemFont(ofSize: 30, weight: .bold)
        let font = base.fontDescriptor.withDesign(.serif).map { UIFont(descriptor: $0, size: 30) } ?? base
        let label = SKLabelNode()
        // A negative width draws the outline and the inside.
        label.attributedText = NSAttributedString(string: text, attributes: [
            .font: font, .foregroundColor: color, .strokeColor: Theme.night, .strokeWidth: -4
        ])
        label.zPosition = Level.word
        stage.addChild(label)
        words.append((label, x, y, 0))
    }

    private func moveWords(_ dt: Double) {
        for index in words.indices {
            words[index].age += dt
            let word = words[index], seen = camera.see(word.x, word.y)
            word.label.position = CGPoint(x: seen.point.x, y: seen.point.y + CGFloat(30 + word.age * 50) * seen.scale)
            word.label.setScale(seen.scale)
            word.label.alpha = min(1, max(0, 2.4 - word.age * 2))
        }
        words.removeAll { word in
            guard word.age >= 1.2 else { return false }
            word.label.removeFromParent()
            return true
        }
    }
}
