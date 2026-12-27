import SpriteKit

/// Draws a swarm and its path with pooled sprites. `View` in Web/src/view.js draws the same.
/// The bridge is in WorldNode+Bridge.swift, the swarm and its light in WorldNode+Swarm.swift.
@MainActor
final class WorldNode: SKNode {
    enum Level {
        static let ground: CGFloat = -10
        static let mist: CGFloat = -5
        static let flat: CGFloat = 20
        static let bar: CGFloat = 390
        static let light: CGFloat = 400
        static let word: CGFloat = 500
        static let front: CGFloat = 600
    }

    private(set) var camera = PathCamera()
    var skin = Skin.all[0].id
    var aura = Aura.all[0].id

    let art: Art
    /// Everything that shakes.
    private let stage: SKNode
    let solids: SpritePool
    let lights: SpritePool
    private let rings: RingPool
    private let panels: RingPool
    private let backdrop: Backdrop
    let words: WordPool
    private(set) var effects = Effects()
    private(set) var watch = HitWatch()
    private(set) var time = 0.0
    var linkGlow = 0.0, readyGlow = 0.0
    /// How fast the bridge rushes by, in units a second.
    private(set) var haste = 0.0
    private var isNew = true
    private let price = SKTexture(image: WordPool.picture("−\(Int(GameConfig.Cycle.toll * 100))%", color: Theme.loss, size: 27))

    init(art: Art) {
        self.art = art
        let stage = SKNode()
        self.stage = stage
        solids = SpritePool(parent: stage, reserve: 900)
        lights = SpritePool(parent: stage, blend: .add, reserve: 220)
        rings = RingPool(parent: stage)
        panels = RingPool(parent: stage)
        words = WordPool(parent: stage, level: Level.word)
        backdrop = Backdrop(art: art)
        super.init()
        backdrop.behind.zPosition = -100
        backdrop.front.zPosition = Level.front
        backdrop.mist.zPosition = Level.mist
        addChild(backdrop.behind)
        addChild(stage)
        addChild(backdrop.mist)
        addChild(backdrop.front)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Created in code") }

    func fit(_ size: CGSize, bottom: CGFloat) {
        camera.fit(size, bottom: bottom)
        backdrop.fit(camera)
    }

    /// For a new run.
    func reset() {
        effects = Effects()
        effects.isCalm = UIAccessibility.isReduceMotionEnabled
        watch = HitWatch()
        words.clear()
        linkGlow = 0
        readyGlow = 0
        haste = 0
        isNew = true
    }

    func note(_ swarm: Swarm) {
        clearOld(swarm.events)
        effects.note(swarm)
        watch.note(swarm.events)
        for case .shift(let form, let x, let y, let added) in swarm.events where added > 0 {
            words.say("+\(added)", x: x, y: y + 30, color: Theme.tint(form), size: 34)
        }
        for case .won(_, let y, _) in swarm.events {
            words.say("×" + swarm.multiplier.formatted(), x: 0, y: y + 50, color: Theme.warm, size: 64)
        }
    }

    /// Before anything new is shown, what belongs to the last gate, phase or cycle goes.
    private func clearOld(_ events: [SwarmEvent]) {
        var isAll = false, isAny = false
        for event in events {
            switch event {
            case .won: isAll = true
            case .shift, .ritual, .lost, .late: isAny = true
            default: break
            }
        }
        guard isAll || isAny else { return }
        effects.clear(isAll: isAll)
        watch.clear(isAll: isAll)
        words.clear()
        guard isAll else { return }
        linkGlow = 0
        readyGlow = 0
    }

    /// True while a heavy hit holds the game for a blink.
    var isHolding: Bool { effects.pause > 0 }
    func wait(_ dt: Double) { effects.wait(dt) }

    // MARK: One frame

    func draw(_ swarm: Swarm, dt: Double) {
        time += dt
        let before = camera.y
        camera.aim(at: swarm, dt: dt, isNew: isNew)
        if !isNew, dt > 0 { haste += ((camera.y - before) / dt - haste) * min(1, dt * 6) }
        isNew = false
        watch.look(at: swarm, dt: dt) { show($0, form: swarm.form) }
        stage.position = CGPoint(x: sin(time * 71) * effects.shake * 3, y: cos(time * 83) * effects.shake * 2.2)
        backdrop.draw(camera, swarmX: swarm.x, time: time)
        drawBridge()
        drawRailing(swarm)
        drawStreaks()
        drawShadows(swarm)
        drawRings(swarm)
        drawPowers(swarm)
        drawCords(swarm)
        drawGates(swarm)
        drawWalls(swarm)
        drawEnemies(swarm)
        drawRitual(swarm)
        drawSpirits(swarm)
        drawFormLight(swarm)
        drawLink(swarm, dt: dt)
        drawSouls(swarm)
        drawFlashes(swarm)
        effects.age(dt)
        words.move(dt, camera: camera)
        solids.finish()
        lights.finish()
        rings.finish()
        panels.finish()
    }

    private func show(_ number: HitWatch.Number, form: Form?) -> Bool {
        let (text, color): (String, UIColor) = switch number.kind {
        case .damage: ("\(number.amount)", Theme.damage)
        case .won: ("+\(number.amount)", Theme.pale(form))
        case .lost: ("−\(number.amount)", Theme.loss)
        }
        return words.murmur(text, x: number.x, y: number.y, color: color, camera: camera)
    }

    // MARK: Tools

    /// A picture that stands on the path, with its feet at the given place. `clear` is for the bridge, which is seen to its end.
    @discardableResult
    func stand(
        _ name: String, _ x: Double, _ y: Double, size: Double = 1, alpha: Double = 1, lift: Double = 0,
        flip: Bool = false, over: CGFloat = 0, isLight: Bool = false, stretch: Double = 1, clear: CGFloat? = nil
    ) -> SKSpriteNode? {
        guard clear != nil || camera.shows(y) else { return nil }
        let seen = camera.see(x, y), scale = seen.scale * CGFloat(size), texture = art.texture(name)
        let full = texture.size()
        let sprite = (isLight ? lights : solids).next(texture)
        sprite.anchorPoint = CGPoint(x: 0.5, y: Art.foot(name))
        sprite.size = CGSize(width: full.width * scale * CGFloat(stretch), height: full.height * scale)
        sprite.position = CGPoint(x: seen.point.x, y: seen.point.y + CGFloat(lift) * scale)
        sprite.xScale = flip ? -abs(sprite.xScale) : abs(sprite.xScale)
        sprite.alpha = CGFloat(alpha) * (clear ?? camera.clear(y))
        sprite.zPosition = camera.depth(y) + over
        return sprite
    }

    /// A picture that lies flat on the path. A color fills white pictures.
    func lay(
        _ name: String, _ x: Double, _ y: Double, size: Double, high: Double? = nil, color: UIColor? = nil, alpha: Double = 1,
        turn: Double = 0, z: CGFloat = 0, isLight: Bool = false, clear: CGFloat? = nil
    ) {
        guard clear != nil || camera.shows(y) else { return }
        let seen = camera.see(x, y), ring = rings.next(art.texture(name))
        ring.frame.position = seen.point
        ring.frame.xScale = seen.scale
        ring.frame.yScale = seen.scale * camera.tilt(y)
        ring.frame.zPosition = Level.flat + z
        ring.sprite.size = CGSize(width: size, height: high ?? size)
        ring.sprite.zRotation = CGFloat(-turn)
        ring.sprite.color = color ?? .white
        ring.sprite.colorBlendFactor = color == nil ? 0 : 1
        ring.sprite.blendMode = isLight ? .add : .alpha
        ring.sprite.alpha = CGFloat(alpha) * (clear ?? camera.clear(y))
    }

    /// A piece of the railing between two places on the path. Its upright lines stay upright, and its beams run to the vanishing point.
    func panel(_ name: String, x: Double, from near: Double, to far: Double, clear: CGFloat, z: CGFloat) {
        let low = camera.see(x, near), high = camera.see(x, far), texture = art.texture(name), full = texture.size()
        let piece = panels.next(texture), slant = Slant(
            across: CGVector(dx: (high.point.x - low.point.x) / full.width, dy: (high.point.y - low.point.y) / full.width),
            up: (low.scale + high.scale) / 2
        )
        piece.frame.position = low.point
        piece.frame.zRotation = slant.outer
        piece.frame.xScale = slant.wide
        piece.frame.yScale = slant.high
        piece.frame.zPosition = z
        piece.sprite.anchorPoint = .zero
        piece.sprite.size = full
        piece.sprite.zRotation = slant.inner
        piece.sprite.alpha = clear
    }

    /// A place on the screen, `up` units above the path.
    func spot(_ x: Double, _ y: Double, up: CGFloat) -> CGPoint {
        let seen = camera.see(x, y)
        return CGPoint(x: seen.point.x, y: seen.point.y + up * seen.scale)
    }

    /// A picture stretched from one place on the screen to another.
    func line(
        _ name: String, from: CGPoint, to: CGPoint, wide: CGFloat, color: UIColor? = nil, alpha: Double, z: CGFloat, isLight: Bool = true
    ) {
        let dx = to.x - from.x, dy = to.y - from.y
        let sprite = (isLight ? lights : solids).next(art.texture(name))
        sprite.anchorPoint = CGPoint(x: 0, y: 0.5)
        sprite.size = CGSize(width: (dx * dx + dy * dy).squareRoot(), height: wide)
        sprite.position = from
        sprite.zRotation = atan2(dy, dx)
        paint(sprite, color)
        sprite.alpha = CGFloat(alpha)
        sprite.zPosition = z
    }

    /// A round light at a place on the screen.
    func glow(_ name: String, at place: CGPoint, wide: CGFloat, color: UIColor, alpha: Double, z: CGFloat = Level.light + 1) {
        let sprite = lights.next(art.texture(name))
        sprite.size = CGSize(width: wide, height: wide)
        sprite.position = place
        paint(sprite, color)
        sprite.alpha = CGFloat(alpha)
        sprite.zPosition = z
    }

    /// A small round picture at a place on the screen.
    private func hang(_ name: String, at place: CGPoint, wide: CGFloat, color: UIColor? = nil, alpha: Double, z: CGFloat) {
        let sprite = solids.next(art.texture(name))
        sprite.size = CGSize(width: wide, height: wide)
        sprite.position = place
        paint(sprite, color)
        sprite.alpha = CGFloat(alpha)
        sprite.zPosition = z
    }

    private func paint(_ sprite: SKSpriteNode, _ color: UIColor?) {
        guard let color else { return }
        sprite.color = color
        sprite.colorBlendFactor = 1
    }

    /// White light over something that was just hit.
    private func strikeLight(_ name: String, _ x: Double, _ y: Double, alpha: Double, size: Double = 1, lift: Double = 0, flip: Bool = false) {
        guard alpha > 0.03 else { return }
        stand("white-" + name, x, y, size: size, alpha: alpha, lift: lift, flip: flip, over: 0.02, isLight: true)
    }

    /// `weak` is the form that hurts it most. Its sign stands beside the bar.
    private func bar(_ x: Double, _ y: Double, up: Double, width: Double, share: Double, color: UIColor = Theme.lime, weak: Form? = nil) {
        guard camera.shows(y) else { return }
        let seen = camera.see(x, y), wide = CGFloat(width) * seen.scale, top = seen.point.y + CGFloat(up) * seen.scale
        let left = seen.point.x - wide / 2, clear = camera.clear(y)
        let back = solids.next(nil), front = solids.next(nil)
        back.color = Theme.night
        back.size = CGSize(width: wide + 4, height: 10)
        front.color = color
        front.size = CGSize(width: max(4, wide * CGFloat(min(1, max(0, share)))), height: 6)
        for (sprite, z) in [(back, Level.bar), (front, Level.bar + 1)] {
            sprite.anchorPoint = CGPoint(x: 0, y: 0.5)
            sprite.alpha = clear
            sprite.zPosition = z
        }
        back.position = CGPoint(x: left - 2, y: top)
        front.position = CGPoint(x: left, y: top)
        guard let weak else { return }
        let sign: [(name: String, size: CGFloat, tint: UIColor?, z: CGFloat)] = [
            ("fill", 22, Theme.night, Level.bar + 2), ("emblem-" + weak.rawValue, 18, nil, Level.bar + 3)
        ]
        for (name, size, tint, z) in sign {
            let sprite = solids.next(art.texture(name))
            sprite.size = CGSize(width: size, height: size)
            sprite.position = CGPoint(x: left - 9, y: top)
            sprite.alpha = clear
            sprite.zPosition = z
            paint(sprite, tint)
        }
    }

    // MARK: On the ground

    /// What stands on the bridge throws a shadow towards the eye.
    private func drawShadows(_ swarm: Swarm) {
        for wall in swarm.walls where wall.hp > 0 { lay("shadow", 0, wall.y - 12, size: 350, high: 74, alpha: 0.9) }
        for gate in swarm.gates where gate.taken == 0 {
            for x in [-132.0, -24, 24, 132] { lay("shadow", x, gate.y - 8, size: 54, high: 40, alpha: 0.8) }
        }
        lay("shadow", 0, swarm.sealY - 12, size: 360, high: 70, alpha: 0.9)
    }

    private func drawRings(_ swarm: Swarm) {
        if swarm.count > 0 {
            if let form = swarm.form {
                let turn: Double
                switch form {
                case .air: turn = time * 2.4
                case .fire: turn = time * 0.5
                case .earth: turn = time * 0.22
                case .lightning: turn = (time * 11).rounded(.down) * 1.7
                }
                let alpha = 0.72 + Double(swarm.level) * 0.09
                lay("rim-" + form.rawValue, swarm.x, swarm.y, size: (swarm.radius + 15) * 2.55, alpha: alpha, turn: turn, z: 2.5)
            }
            lay(
                "aura-" + aura, swarm.x, swarm.y, size: (swarm.radius + 12) * 2.1, color: Theme.tint(swarm.form),
                alpha: swarm.isLinked ? 1 : 0.4, turn: time * (swarm.isLinked ? 1.6 : 0.3), z: 3
            )
        }
        for blast in swarm.blasts {
            let size = blast.radius * 2.15, share = 1 - blast.left / blast.warn
            lay("target", blast.x, blast.y, size: size, alpha: 0.95, turn: time, z: 6)
            lay("fill", blast.x, blast.y, size: size * share, color: Theme.lime, alpha: 0.42, z: 7)
        }
    }

    /// Spikes that still hold glow, more so when the swarm would lose spirits to them.
    private func drawCords(_ swarm: Swarm) {
        for cord in swarm.cords where camera.shows(cord.y) {
            stand(cord.isCut ? "cordcut" : "cord", 0, cord.y)
            guard !cord.isCut, cord.y - swarm.y < 260 else { continue }
            let alpha = (swarm.isLinked ? 0.25 : 0.55) + 0.2 * sin(time * 9), scale = camera.see(0, cord.y).scale
            line(
                "tether", from: spot(-150, cord.y, up: 0), to: spot(150, cord.y, up: 0), wide: 22 * scale,
                color: Theme.lime, alpha: alpha, z: Level.flat + 2.2
            )
        }
    }

    // MARK: What stands on the path

    /// The picture of a gate, and where its seal hangs. All four are EmirHAN's paintings.
    /// The drawn `gate-lightning` stays in the atlas, but the game does not show it.
    private func look(of form: Form) -> (picture: String, sealUp: CGFloat, sealWide: Double) {
        switch form {
        case .air, .earth: ("gate-" + form.rawValue, 44, 56)
        case .fire: ("gate-fire", 51, 56)
        case .lightning: ("gate-lightning-painted", 50, 60)
        }
    }

    private func drawGates(_ swarm: Swarm) {
        for gate in swarm.gates where camera.shows(gate.y) {
            for (side, form) in [(-1, gate.left), (1, gate.right)] {
                let x = Double(side) * 78
                guard gate.taken == 0 else {
                    let left = 0.45 * min(1, max(0, 1 - (swarm.y - gate.y) / 60))
                    if left > 0 { stand(look(of: form).picture, x, gate.y, size: 0.92, alpha: left) }
                    continue
                }
                stand(look(of: form).picture, x, gate.y, size: 0.92)
                let isRisky = gate.risk == side, isStronger = swarm.form == form && swarm.level < GameConfig.Form.maxLevel
                gateLight(form, x, gate.y, isStronger: isStronger || isRisky)
                if isRisky { showPrice(x, gate.y) }
            }
        }
    }

    /// The price of a risky gate stands on its planks.
    private func showPrice(_ x: Double, _ y: Double) {
        let seen = camera.see(x, y), sprite = solids.next(price), size = price.size()
        sprite.size = CGSize(width: size.width * seen.scale, height: size.height * seen.scale)
        sprite.position = CGPoint(x: seen.point.x, y: seen.point.y + 17 * seen.scale)
        sprite.alpha = camera.clear(y)
        sprite.zPosition = camera.depth(y) + 0.06
    }

    /// A pulsing ring and rising sparks. Two arrows mean that this gate makes the present form stronger.
    private func gateLight(_ form: Form, _ x: Double, _ y: Double, isStronger: Bool) {
        let scale = camera.see(x, y).scale, beat = 0.5 + 0.5 * sin(time * 3 + x), clear = Double(camera.clear(y)), z = camera.depth(y) + 0.03
        let look = self.look(of: form), wide = CGFloat(look.sealWide * (1 + beat * 0.2)) * scale
        glow("circle", at: spot(x, y, up: look.sealUp), wide: wide, color: Theme.tint(form), alpha: (0.35 + beat * 0.3) * clear, z: z)
        for index in 0..<6 {
            let turn = time * 0.7 + Double(index) / 6, rise = turn - turn.rounded(.down)
            let place = spot(x + (Backdrop.number(index, 41) - 0.5) * 84, y, up: CGFloat(rise * 100))
            glow("spark", at: place, wide: 13 * scale, color: Theme.pale(form), alpha: sin(rise * .pi) * clear, z: z)
        }
        // The sign of the attack hangs on the beam.
        let sign = spot(x, y, up: 92)
        hang("fill", at: sign, wide: 34 * scale, color: Theme.night, alpha: clear, z: z + 0.01)
        hang("emblem-" + form.rawValue, at: sign, wide: 27 * scale, alpha: clear, z: z + 0.02)
        if form == .lightning { crackle(x, y, alpha: 0.85 * clear, z: z + 0.03) }
        guard isStronger else { return }
        for up in [140.0, 151] {
            let top = spot(x, y, up: CGFloat(up + beat * 5))
            for side in [-1.0, 1] {
                let low = CGPoint(x: top.x + CGFloat(side * 12) * scale, y: top.y - 9 * scale)
                line("rope", from: top, to: low, wide: 6 * scale, color: Theme.pale(form), alpha: clear, z: z, isLight: false)
            }
        }
    }

    /// Arcs over the pillars and the beam of a gate.
    private func crackle(_ x: Double, _ y: Double, alpha: Double, z: CGFloat) {
        let beat = Int(time * 12), wide = 15 * camera.see(x, y).scale
        for index in 0..<3 {
            let place = beat + index * 5
            let from = spot(x + (Backdrop.number(place, 81) - 0.5) * 130, y, up: CGFloat(14 + Backdrop.number(place, 82) * 104))
            let to = spot(x + (Backdrop.number(place, 83) - 0.5) * 130, y, up: CGFloat(14 + Backdrop.number(place, 84) * 104))
            line((beat + index) % 2 == 0 ? "chain" : "zigzag", from: from, to: to, wide: wide * 2.2, alpha: alpha, z: z)
        }
    }

    private func drawWalls(_ swarm: Swarm) {
        for (index, wall) in swarm.walls.enumerated() where camera.shows(wall.y) {
            guard wall.hp > 0 else {
                stand("wallbroken", 0, wall.y, alpha: 0.75)
                continue
            }
            let share = wall.hp / wall.maxHP, glow = watch.glow(HitWatch.wall(index)), x = sin(time * 90) * glow * 2.2
            let name = share > 0.66 ? "wall0" : share > 0.3 ? "wall1" : "wall2"
            stand(name, x, wall.y)
            strikeLight(name, x, wall.y, alpha: glow * 0.38)
            // Fire eats its way along the planks. Other forms only leave a few embers in the cracks.
            let flames = Int(((1 - share) * (swarm.form == .fire ? 11 : 3)).rounded()), beat = Int(time * 10)
            for flame in 0..<flames {
                stand(
                    "flame", (Backdrop.number(flame, 31) - 0.5) * 280, wall.y, size: 0.8 + Backdrop.number(flame + beat, 32) * 0.5,
                    alpha: 0.95, lift: 6 + Backdrop.number(flame, 33) * 30, flip: (flame + beat) % 2 == 0, over: 0.04
                )
            }
            if wall.y - swarm.y < 210, wall.y > swarm.y - 40 {
                bar(0, wall.y, up: 100, width: 130, share: share, color: share > 0.3 ? Theme.warm : Theme.nearlyBroken, weak: .fire)
            }
        }
    }

    private func drawEnemies(_ swarm: Swarm) {
        for enemy in swarm.enemies where camera.shows(enemy.y) {
            let phase = time * (enemy.kind == .imp ? 9 : 2.5) + Double(enemy.id) * 1.7
            // Whoever is thrown leaves the ground for a moment.
            let thrown = min(1, (enemy.slideX * enemy.slideX + enemy.slideY * enemy.slideY).squareRoot() / 420)
            var lift = thrown * 24
            switch enemy.kind {
            case .imp: lift += abs(sin(phase)) * 7
            case .hexer: lift += 8 + sin(phase) * 4
            case .brute: lift += enemy.warn > 0 ? 10 : 0
            }
            let name = enemy.isChief ? "oni" : enemy.kind.rawValue
            let full = art.texture(name).size(), glow = watch.glow(enemy.id)
            let size = 1 + glow * 0.08, isFlipped = enemy.x <= swarm.x
            lay("shadow", enemy.x, enemy.y, size: Double(full.width), alpha: 0.8, z: 2)
            stand(name, enemy.x, enemy.y, size: size, lift: lift, flip: isFlipped, stretch: 1 + thrown * 0.35)
            strikeLight(name, enemy.x, enemy.y, alpha: glow * 0.42, size: size, lift: lift, flip: isFlipped)
            if enemy.held > 0 {
                // A net of sparks holds it.
                let part = Double(full.height) / 112
                stand(
                    "grid", enemy.x, enemy.y, size: max(0.62, part), alpha: 0.9, lift: 50 * part, flip: Int(time * 14) % 2 == 0,
                    over: 0.03, isLight: true
                )
            }
            let isBlocking = enemy.kind == .brute && enemy.isAwake && enemy.y - swarm.y < 200
            guard enemy.kind != .imp, isBlocking || enemy.hp < enemy.maxHP else { continue }
            bar(
                enemy.x, enemy.y, up: Double(full.height) * 0.95, width: Double(full.width) * 0.7, share: enemy.hp / enemy.maxHP,
                weak: enemy.kind == .brute ? .earth : nil
            )
        }
    }

    private func drawRitual(_ swarm: Swarm) {
        if let passed = swarm.passed, swarm.y < passed.shrineY {
            // The freed shrine opens for the swarm that bursts through it.
            stand("shrinefree", 0, passed.shrineY, size: 1.1, alpha: min(1, (passed.shrineY - swarm.y) / 90))
            stand("sealbroken", 0, passed.sealY)
        }
        guard swarm.y > swarm.arena - 1400 else { return }
        stand("shrine", 0, swarm.shrine.y, size: 1.1)
        let glow = watch.glow(HitWatch.seal), x = sin(time * 90) * glow * 2, name = "seal\(swarm.cracks)"
        stand(name, x, swarm.sealY, alpha: 0.94 + 0.06 * sin(time * 4))
        strikeLight(name, x, swarm.sealY, alpha: glow * 0.3)
    }

    // MARK: Short effects

    /// A painted effect that faces the eye.
    private func show(_ flash: Flash, x: Double, y: Double) {
        guard camera.shows(y) else { return }
        let left = 1 - flash.share, seen = camera.see(x, y), texture = art.texture(flash.name), full = texture.size()
        let size = CGFloat(flash.size * (0.65 + 0.35 * (1 - left * left * left))) * seen.scale
        let sprite = (flash.isLight ? lights : solids).next(texture)
        sprite.size = CGSize(width: full.width * size, height: full.height * size)
        sprite.position = CGPoint(x: seen.point.x, y: seen.point.y + CGFloat(flash.lift) * seen.scale)
        sprite.zRotation = CGFloat(-flash.turn - flash.spin * flash.share)
        sprite.alpha = CGFloat(min(1, left * 2.2))
        sprite.zPosition = Level.light - 0.6
    }

    private func drawFlashes(_ swarm: Swarm) {
        for flash in effects.flashes where flash.age >= 0 {
            let share = flash.share, left = 1 - share, seen = camera.see(flash.x, flash.y)
            switch flash.kind {
            case .slash, .bolt:
                // Bolts are painted, so they keep their own colors.
                let isBolt = flash.kind == .bolt, name = !isBolt ? "slash" : flash.toX > flash.x ? "chain" : "zigzag"
                line(
                    name, from: spot(flash.x, flash.y, up: 12), to: spot(flash.toX, flash.toY, up: 14), wide: CGFloat(flash.size) * seen.scale,
                    color: isBolt ? nil : flash.color, alpha: left, z: Level.light
                )
            case .dart:
                let from = spot(flash.x, flash.y, up: 12), to = spot(flash.toX, flash.toY, up: 14), part = CGFloat(share), wide = 46 * seen.scale
                let sprite = lights.next(art.texture("dart"))
                sprite.anchorPoint = CGPoint(x: 0.7, y: 0.5)
                sprite.size = CGSize(width: wide, height: wide * 0.45)
                sprite.position = CGPoint(x: from.x + (to.x - from.x) * part, y: from.y + (to.y - from.y) * part)
                sprite.zRotation = atan2(to.y - from.y, to.x - from.x)
                sprite.alpha = CGFloat(min(1, left * 3))
                sprite.zPosition = Level.light
            case .art:
                show(flash, x: flash.isBound ? swarm.x : flash.x + (flash.toX - flash.x) * share, y: flash.isBound ? swarm.y : flash.y + (flash.toY - flash.y) * share)
            case .pop:
                let wide = CGFloat(flash.size * (0.5 + share)) * seen.scale
                glow("glow", at: spot(flash.x, flash.y, up: 12), wide: wide, color: flash.color, alpha: left * 0.9)
            case .ring:
                lay("circle", flash.x, flash.y, size: flash.size * (0.2 + 0.8 * share), color: flash.color, alpha: left, z: 8, isLight: true)
            case .shard:
                let x = flash.x + (flash.toX - flash.x) * share, y = flash.y + (flash.toY - flash.y) * share
                let sprite = solids.next(art.texture("shard")), wide = CGFloat(flash.size) * camera.see(x, y).scale
                sprite.size = CGSize(width: wide, height: wide)
                sprite.position = spot(x, y, up: CGFloat(20 + 4 * flash.lift * share * left))
                sprite.zRotation = CGFloat(-flash.turn * flash.age)
                paint(sprite, flash.color)
                sprite.alpha = CGFloat(min(1, left * 2.5))
                sprite.zPosition = Level.light - 1
            case .mote:
                let out = 1 - left * left, x = flash.x + (flash.toX - flash.x) * out, y = flash.y + (flash.toY - flash.y) * out
                let place = spot(x, y, up: CGFloat(12 + sin(share * .pi) * 20))
                glow("spark", at: place, wide: CGFloat(flash.size * (1.2 - share * 0.6)) * seen.scale, color: flash.color, alpha: left)
            case .ward:
                let size = flash.size * (0.35 + 0.65 * (1 - left * left * left))
                stand("ward", flash.x, flash.y, size: size * 1.2 / 230, alpha: min(1, left * 2))?.zPosition = Level.flat + 4
            case .sweep:
                let x = flash.x + (flash.toX - flash.x) * share, y = flash.y + (flash.toY - flash.y) * share
                let wide = flash.size * (0.7 + 0.6 * share)
                lay("gust", x, y, size: wide, high: wide * 0.61, alpha: min(1, left * 2.5), z: 7.4)
            case .slab:
                let high = min(1, share * 6) * (share > 0.6 ? 1 - (share - 0.6) * 1.6 : 1)
                stand(flash.name.isEmpty ? flash.x > 0 ? "slab" : "slab-low" : flash.name, flash.x, flash.y, size: flash.size * high, alpha: min(1, left * 3))
            case .flame:
                stand(
                    "flame", flash.x, flash.y, size: flash.size * (0.7 + share * 0.5), alpha: left, lift: 8 + share * 16,
                    flip: flash.x < flash.toX, over: 0.05
                )
            }
        }
    }
}
