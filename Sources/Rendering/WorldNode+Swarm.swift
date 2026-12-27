import SpriteKit

/// The spirits, the light of their form, and the link between them.
extension WorldNode {
    func drawSpirits(_ swarm: Swarm) {
        let name = "spirit-\(skin)-\(swarm.form?.rawValue ?? "none")"
        let isBurst = swarm.phase == .burst, alpha = swarm.calm > 0 && !isBurst && sin(time * 24) > 0.3 ? 0.4 : 1
        for (index, spirit) in swarm.spirits.enumerated() {
            let y = spirit.y, size = 0.86 + Double(spirit.id % 5) * 0.055
            let lift = (isBurst ? 12 : 3) + sin(time * 5 + Double(spirit.id) * 2.1) * 2.5
            let shape = effects.shape(of: spirit, in: swarm), stretch = shape.wide / shape.high
            stand(name, spirit.x + shape.x, y, size: size * shape.high, alpha: alpha, lift: lift + shape.lift, stretch: stretch)
            if spirit.armor > 0 {
                stand(
                    spirit.armor > 1 ? "armor2" : "armor1", spirit.x + shape.x, y, size: size * shape.high, alpha: 0.9,
                    lift: 13 + lift + shape.lift, over: 0.05, stretch: stretch
                )
            }
            drawTrail(of: spirit, index: index, swarm: swarm)
        }
    }

    /// Air leaves streaks behind each spirit, fire leaves tongues of flame that rise, and earth kicks up dust.
    private func drawTrail(of spirit: Spirit, index: Int, swarm: Swarm) {
        if swarm.form == .air {
            let long = 56 + 16 * sin(time * 13 + Double(index) * 2), scale = camera.see(spirit.x, spirit.y).scale
            let end = spot(spirit.x + (spirit.x - swarm.targetX) * 0.12, spirit.y - long, up: 6)
            line(
                "streak", from: spot(spirit.x, spirit.y, up: 11), to: end, wide: 13 * scale, color: Theme.tint(.air), alpha: 0.75,
                z: camera.depth(spirit.y) - 0.04, isLight: false
            )
        } else if swarm.form == .earth, index % 3 == 0 {
            let way = time * 1.7 + Double(index) * 0.37, age = way - way.rounded(.down)
            lay(
                "glow", spirit.x + sin(Double(index) * 2.4) * 8, spirit.y - 8 - age * 22, size: 12 + age * 20,
                color: Theme.dust, alpha: 0.6 * (1 - age), z: 4
            )
        } else if swarm.form == .fire, index % 2 == 0 {
            let size = 0.75 + 0.2 * sin(time * 17 + Double(index)), isFlipped = (Int(time * 9) + index) % 2 == 0
            stand("flame", spirit.x, spirit.y, size: size, alpha: 0.55, lift: 20, flip: isFlipped, over: -0.04)
        }
    }

    /// Embers over a burning swarm, and arcs that jump between spirits of lightning.
    func drawFormLight(_ swarm: Swarm) {
        if swarm.form == .fire {
            for index in 0..<(8 + swarm.level * 4) {
                let turn = Double(index) * 2.4, far = swarm.radius * Backdrop.number(index, 63).squareRoot()
                let way = time * (0.8 + Backdrop.number(index, 61) * 0.6) + Backdrop.number(index, 62), rise = way - way.rounded(.down)
                let x = swarm.x + cos(turn) * far, y = swarm.y + sin(turn) * far * 0.8
                var place = spot(x, y, up: CGFloat(14 + rise * 62))
                place.x += CGFloat(sin(time * 4 + Double(index)) * 6)
                glow("spark", at: place, wide: 14 * camera.see(x, y).scale, color: Theme.ember, alpha: 1 - rise)
            }
        }
        guard swarm.form == .lightning, swarm.count > 1 else { return }
        // A few new arcs several times a second.
        let beat = Int(time * 13)
        // Right after the gate the whole swarm crackles.
        for index in 0..<(3 + swarm.level * 2 + Int((effects.crackle * 3).rounded(.up))) {
            let one = Int(Backdrop.number(beat + index * 7, 51) * Double(swarm.count))
            let two = Int(Backdrop.number(beat + index * 7, 52) * Double(swarm.count))
            guard one != two else { continue }
            let from = swarm.spirits[one], to = swarm.spirits[two]
            line(
                (index + beat) % 2 == 0 ? "chain" : "zigzag", from: spot(from.x, from.y, up: 15), to: spot(to.x, to.y, up: 15),
                wide: 36 * camera.see(from.x, from.y).scale, alpha: 0.95, z: Level.light
            )
        }
    }

    /// The great attacks: burning ground, an ember in the air and blades of wind.
    func drawPowers(_ swarm: Swarm) {
        for fire in swarm.fires {
            // The flames flicker, because the picture is mirrored several times a second.
            stand(
                "scorch", fire.x, fire.y, size: fire.radius * (2.75 + 0.12 * sin(time * 13)) / 144, alpha: min(1, fire.left * 2.2),
                flip: (Int(time * 9) + fire.id) % 2 == 0
            )?.zPosition = Level.flat + 1
        }
        for ember in swarm.embers {
            // The ring shows where it will land.
            lay("circle", ember.x, ember.y, size: ember.radius * 2, color: Theme.tint(.fire), alpha: 0.7, turn: time * 2, z: 5)
            let share = 1 - ember.left / GameConfig.Ember.flight
            func place(_ share: Double) -> CGPoint {
                let x = ember.fromX + (ember.x - ember.fromX) * share, y = ember.fromY + (ember.y - ember.fromY) * share
                return spot(x, y, up: CGFloat(20 + 340 * share * (1 - share)))
            }
            let texture = art.texture(swarm.embers.count > 1 ? "volley" : "ember"), full = texture.size(), here = place(share), next = place(share + 0.03)
            let scale = 1.05 * camera.see(ember.x, ember.fromY + (ember.y - ember.fromY) * share).scale, sprite = solids.next(texture)
            // The burning head goes first, so it looks along its way.
            sprite.anchorPoint = CGPoint(x: 0.8, y: 0.5)
            sprite.size = CGSize(width: full.width * scale, height: full.height * scale)
            sprite.position = here
            sprite.zRotation = atan2(next.y - here.y, next.x - here.x)
            sprite.alpha = 1
            sprite.zPosition = Level.light - 1
        }
        for gust in swarm.gusts {
            let wide = gust.half * 2.5, left = min(1, gust.left / 60)
            for (index, (back, alpha)) in [(34.0, 0.25), (17.0, 0.5), (0.0, 1.0)].enumerated() {
                let size = wide * (1 - back * 0.006)
                lay("gust", gust.x, gust.y - back, size: size, high: wide * 0.61, alpha: alpha * left, z: 7.5 + CGFloat(index) * 0.1)
            }
        }
    }

    // MARK: Spirit Link

    /// The outermost spirits hold a net of light: thin while the link is charged, bright while it cuts.
    func drawLink(_ swarm: Swarm, dt: Double) {
        let link = GameConfig.Link.self
        let isReady = swarm.isHeld && swarm.spread < 0.4 && swarm.count >= link.least && swarm.energy > link.ignite
        linkGlow = min(1, max(0, linkGlow + (swarm.isLinked ? 8 : -6) * dt))
        readyGlow = min(1, max(0, readyGlow + (isReady ? 5 : -6) * dt))
        let strength = max(linkGlow, readyGlow * 0.3)
        guard strength > 0, swarm.count > 0 else { return }
        let knots = swarm.spirits.suffix(14)
            .map { (dx: $0.x - swarm.x, dy: $0.y - swarm.y) }
            .sorted { atan2($0.dy, $0.dx) < atan2($1.dy, $1.dx) }
        let scale = camera.see(swarm.x, swarm.y).scale
        let places = knots.map { spot(swarm.x + $0.dx * 1.16, swarm.y + $0.dy * 1.16, up: 22) }
        for (step, wide) in [(5, CGFloat(3)), (1, 6.5)] {
            for index in places.indices {
                let alpha = strength * (step == 1 ? 1 : 0.4) * (0.8 + 0.2 * sin(time * 16 + Double(index) * 1.3))
                tie(places[index], places[(index + step) % places.count], wide: wide * scale, form: swarm.form, alpha: alpha)
            }
        }
        for place in places {
            glow("spark", at: place, wide: 17 * scale, color: Theme.pale(swarm.form), alpha: strength, z: Level.light + 0.4)
        }
        if linkGlow > 0 { reach(for: swarm, from: places, scale: scale) }
    }

    /// Threads to whatever the link burns.
    private func reach(for swarm: Swarm, from places: [CGPoint], scale: CGFloat) {
        if swarm.phase == .ritual, swarm.sealY - swarm.y < swarm.radius + GameConfig.Link.sight {
            for (index, from) in places.sorted(by: { $0.y > $1.y }).prefix(5).enumerated() {
                let x = swarm.x + Double(index - 2) * 34 + sin(time * 9 + Double(index)) * 10
                let goal = spot(x, swarm.sealY, up: CGFloat(46 + index % 2 * 30))
                tie(from, goal, wide: 8 * scale, form: swarm.form, alpha: linkGlow * (0.75 + 0.25 * sin(time * 24 + Double(index) * 2)))
            }
        }
        var left = 9
        for enemy in swarm.enemies where left > 0 && enemy.isAwake {
            guard swarm.isWithin(enemy.x, enemy.y, swarm.radius + GameConfig.Link.reach + GameConfig.foe(enemy.kind).radius) else { continue }
            let goal = spot(enemy.x, enemy.y, up: 14)
            func gap(_ place: CGPoint) -> CGFloat { (place.x - goal.x) * (place.x - goal.x) + (place.y - goal.y) * (place.y - goal.y) }
            guard let near = places.min(by: { gap($0) < gap($1) }) else { return }
            tie(near, goal, wide: 7 * scale, form: swarm.form, alpha: linkGlow * (0.75 + 0.25 * sin(time * 22 + Double(left))))
            left -= 1
        }
    }

    /// One tether: a dark rim, a colored light and a white core.
    private func tie(_ from: CGPoint, _ to: CGPoint, wide: CGFloat, form: Form?, alpha: Double) {
        line("rope", from: from, to: to, wide: wide, color: Theme.deep(form), alpha: alpha, z: Level.light - 0.5, isLight: false)
        line("thread", from: from, to: to, wide: wide * 2.2, color: Theme.tint(form), alpha: alpha * 0.55, z: Level.light + 0.2)
        line("tether", from: from, to: to, wide: wide * 1.1, color: .white, alpha: alpha, z: Level.light + 0.3)
    }

    // MARK: Soul Harvest

    /// Sparks wait where a foe fell. Once caught, they fly into the swarm with a bright tail.
    func drawSouls(_ swarm: Swarm) {
        for soul in swarm.souls where camera.shows(soul.y) {
            let scale = camera.see(soul.x, soul.y).scale, alpha = min(1, GameConfig.Soul.life - soul.age), place = spot(soul.x, soul.y, up: 13)
            if soul.isCaught {
                let dx = soul.x - swarm.x, dy = soul.y - swarm.y, far = max(1, (dx * dx + dy * dy).squareRoot())
                let end = spot(soul.x + dx / far * 46, soul.y + dy / far * 46, up: 13)
                line("streak", from: place, to: end, wide: 15 * scale, color: Theme.soul, alpha: 0.9, z: Level.light)
            }
            let size = 30 * (0.93 + 0.07 * sin(time * 6 + Double(soul.id)))
            glow("soul", at: place, wide: CGFloat(size) * scale, color: Theme.soul, alpha: alpha)
        }
    }
}
