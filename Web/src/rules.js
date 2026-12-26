// The rules of the game, without any drawing. Sources/Core and Sources/Config hold the same rules and numbers in Swift.
// Units: the path is 300 wide, from -150 to 150. y grows in walking direction. Times are in seconds.
const FORMS = ['air', 'fire', 'earth', 'lightning']

const CONFIG = {
  step: 1 / 60,
  lane: 150,
  swarm: {
    start: 20, cap: 120, walk: 100, busyWalk: 0.55, steer: 620, arenaSteer: 420, follow: 11,
    gathered: 7.6, spread: 13.5, change: 4.5, bodies: 7, edge: 14,
    range: 46, cooldown: 0.55, damage: 1, revive: 24, reviveCalm: 2.5
  },
  form: {
    maxLevel: 3, power: 0.2, gift: 3,
    airGift: 7, airShare: 0.18, airWalk: 1.18, airCooldown: 0.68, airDodge: 0.35,
    fireRadius: 34, fireRadiusStep: 7, fireSplash: 0.55, fireWall: 4.5,
    earthPush: 7, earthBrute: 2.2, earthMend: 6,
    boltJumps: 2, boltReach: 74, boltShare: 0.65
  },
  link: { least: 10, ignite: 0.2, seconds: 3.6, restGathered: 9, restSpread: 3.6, reach: 20, sight: 55, damage: 3.5, perSpirit: 0.06, bolt: 1.5 },
  blast: { most: 14 },
  soul: { perSpirit: 1.7, pullGathered: 26, pullSpread: 88, speed: 330, life: 7, drift: 34 },
  imp: { hp: 3, radius: 11, walk: 62, sight: 330, reach: 15, cooldown: 1.25, souls: 1 },
  brute: { hp: 46, radius: 27, walk: 20, sight: 330, reach: 62, cooldown: 2.5, warn: 0.85, smash: 50, souls: 9 },
  hexer: { hp: 9, radius: 14, walk: 0, sight: 400, keep: 60, cooldown: 2.9, warn: 1.05, smash: 40, souls: 3 },
  wall: { thick: 16, souls: 6 },
  cord: { gap: 44, bite: 5 },
  ritual: {
    depth: 330, shrineY: 430, shrineRadius: 62, leap: 130, circle: 50, need: 100, rate: 13, perSpirit: 0.42, match: 2,
    wave: 4.6, cast: 3.3, warn: 1.2, smash: 40, stun: 3.5, burst: 90, spots: [[-92, 95], [92, 165], [-30, 268]]
  },
  growth: 0.25,
  stars: [30, 55]
}

// What can be bought with essence. Every level changes one number a little.
const UPGRADES = {
  start: { levels: 8, cost: 60, grow: 1.5, step: 3 },
  harvest: { levels: 6, cost: 80, grow: 1.55, step: 0.07 },
  link: { levels: 6, cost: 80, grow: 1.55, step: 0.12 }
}

function upgradeCost(kind, level) { return Math.round(UPGRADES[kind].cost * Math.pow(UPGRADES[kind].grow, level) / 5) * 5 }

// Each stage teaches one thing and then mixes it with what came before.
const STAGES = [
  {
    id: 1, length: 2500, shrine: 260, wave: 3, ritual: ['fire', 'air', 'earth'],
    items: [
      { at: 260, kind: 'imps', count: 6, x: 0 },
      { at: 520, kind: 'gate', left: 'air', right: 'fire' },
      { at: 760, kind: 'imps', count: 8, x: -50 },
      { at: 900, kind: 'imps', count: 8, x: 60 },
      { at: 1130, kind: 'cords', count: 3 },
      { at: 1390, kind: 'gate', left: 'fire', right: 'earth' },
      { at: 1640, kind: 'wall', hp: 90 },
      { at: 1690, kind: 'imps', count: 7, x: 0 },
      { at: 1960, kind: 'imps', count: 10, x: 30 },
      { at: 2180, kind: 'brutes', xs: [-30] }
    ]
  },
  {
    id: 2, length: 2900, shrine: 400, wave: 4, ritual: ['earth', 'fire', 'lightning'],
    items: [
      { at: 260, kind: 'imps', count: 9, x: 0 },
      { at: 500, kind: 'gate', left: 'earth', right: 'lightning' },
      { at: 760, kind: 'imps', count: 14, x: 0 },
      { at: 1000, kind: 'brutes', xs: [-65, 65] },
      { at: 1240, kind: 'gate', left: 'fire', right: 'air' },
      { at: 1450, kind: 'cords', count: 4 },
      { at: 1700, kind: 'wall', hp: 150 },
      { at: 1800, kind: 'hexers', xs: [-80, 80] },
      { at: 2040, kind: 'gate', left: 'earth', right: 'lightning' },
      { at: 2290, kind: 'imps', count: 16, x: -20 },
      { at: 2550, kind: 'brutes', xs: [0] }
    ]
  },
  {
    id: 3, length: 3200, shrine: 550, wave: 4, ritual: ['lightning', 'air', 'fire'],
    items: [
      { at: 250, kind: 'imps', count: 12, x: 0 },
      { at: 480, kind: 'gate', left: 'fire', right: 'air' },
      { at: 720, kind: 'hexers', xs: [-90, 0, 90] },
      { at: 940, kind: 'cords', count: 4 },
      { at: 1200, kind: 'gate', left: 'lightning', right: 'fire' },
      { at: 1450, kind: 'imps', count: 22, x: 0 },
      { at: 1700, kind: 'wall', hp: 200 },
      { at: 1760, kind: 'imps', count: 10, x: 0 },
      { at: 1990, kind: 'gate', left: 'air', right: 'earth' },
      { at: 2230, kind: 'brutes', xs: [-70, 70] },
      { at: 2330, kind: 'hexers', xs: [0] },
      { at: 2580, kind: 'cords', count: 5 },
      { at: 2830, kind: 'imps', count: 16, x: 40 }
    ]
  },
  {
    id: 4, length: 3500, shrine: 600, wave: 4, ritual: ['air', 'earth', 'lightning'],
    items: [
      { at: 250, kind: 'imps', count: 14, x: -30 },
      { at: 470, kind: 'gate', left: 'lightning', right: 'earth' },
      { at: 700, kind: 'brutes', xs: [0] },
      { at: 780, kind: 'imps', count: 14, x: 0 },
      { at: 1040, kind: 'cords', count: 5 },
      { at: 1290, kind: 'gate', left: 'earth', right: 'fire' },
      { at: 1530, kind: 'wall', hp: 230 },
      { at: 1630, kind: 'hexers', xs: [-85, 85] },
      { at: 1840, kind: 'imps', count: 20, x: 0 },
      { at: 2070, kind: 'gate', left: 'air', right: 'lightning' },
      { at: 2300, kind: 'hexers', xs: [-90, 0, 90] },
      { at: 2420, kind: 'imps', count: 16, x: 0 },
      { at: 2660, kind: 'gate', left: 'fire', right: 'earth' },
      { at: 2890, kind: 'brutes', xs: [-75, 75] },
      { at: 3120, kind: 'wall', hp: 200 }
    ]
  },
  {
    id: 5, length: 3900, shrine: 720, wave: 4, ritual: ['fire', 'lightning', 'earth'],
    items: [
      { at: 250, kind: 'imps', count: 16, x: 0 },
      { at: 460, kind: 'gate', left: 'air', right: 'earth' },
      { at: 700, kind: 'cords', count: 5 },
      { at: 950, kind: 'brutes', xs: [-60, 60] },
      { at: 1190, kind: 'gate', left: 'fire', right: 'lightning' },
      { at: 1430, kind: 'wall', hp: 240 },
      { at: 1500, kind: 'imps', count: 18, x: 0 },
      { at: 1740, kind: 'hexers', xs: [-90, 0, 90] },
      { at: 1960, kind: 'gate', left: 'earth', right: 'air' },
      { at: 2200, kind: 'brutes', xs: [-80, 0, 80] },
      { at: 2470, kind: 'cords', count: 6 },
      { at: 2740, kind: 'gate', left: 'lightning', right: 'fire' },
      { at: 2980, kind: 'imps', count: 26, x: 0 },
      { at: 3220, kind: 'wall', hp: 260 },
      { at: 3310, kind: 'hexers', xs: [-80, 80] },
      { at: 3540, kind: 'brutes', xs: [0] }
    ]
  }
]

// After the last shrine the path starts again with more corruption.
function stageOf(number) {
  const base = STAGES[(number - 1) % STAGES.length]
  return { ...base, number, corruption: 1 + CONFIG.growth * Math.floor((number - 1) / STAGES.length) }
}

function essenceFor(number, won, survivors, share, isFirst) {
  if (!won) return Math.floor(4 + 16 * share)
  return 30 + 8 * Math.min(number, 20) + Math.floor(survivors / 2) + (isFirst ? 40 : 0)
}

// The places in the swarm, from the middle outwards, turned by the golden angle each time.
const SLOTS = (() => {
  const turnX = -0.7373688780783197, turnY = 0.6754902942615238, slots = []
  let x = 1, y = 0
  for (let i = 0; i < CONFIG.swarm.cap; i++) {
    const far = Math.sqrt(i + 0.35)
    slots.push([x * far, y * far])
    const next = x * turnX - y * turnY
    y = x * turnY + y * turnX
    x = next
  }
  return slots
})()

const clamp = (value, low, high) => Math.min(high, Math.max(low, value))

class Swarm {
  constructor(number, levels = { start: 0, harvest: 0, link: 0 }) {
    this.stage = stageOf(number)
    this.seed = (number * 7919 + 17) >>> 0
    this.levels = levels
    this.phase = 'path' // path, ritual, won, lost
    this.time = 0
    this.x = 0
    this.y = 0
    this.targetX = 0
    this.isHeld = false
    this.spread = 1
    this.form = null
    this.level = 0
    this.energy = 1
    this.isLinked = false
    this.spirits = []
    this.enemies = []
    this.blasts = []
    this.souls = []
    this.soulBank = 0
    this.mend = 0
    this.calm = 0
    this.harvested = 0
    this.lost = 0
    this.peak = 0
    this.wasRevived = false
    this.nextId = 1
    this.events = []
    this.gates = []
    this.cords = []
    this.walls = []
    this.arena = this.stage.length
    this.obelisks = CONFIG.ritual.spots.map((spot, i) => ({
      x: spot[0], y: this.arena + spot[1], form: this.stage.ritual[i], charge: 0, isLit: false
    }))
    const shrineHp = this.stage.shrine * this.stage.corruption
    this.shrine = { x: 0, y: this.arena + CONFIG.ritual.shrineY, hp: shrineHp, maxHp: shrineHp }
    this.waveIn = 1.5
    this.castIn = 2.2
    this.waves = 0
    this.grow(CONFIG.swarm.start + UPGRADES.start.step * levels.start, 0, 0)
    for (const item of this.stage.items) this.place(item)
  }

  random() {
    // mulberry32: the same numbers in every language with 32-bit whole numbers.
    this.seed = (this.seed + 0x6D2B79F5) >>> 0
    let t = this.seed
    t = Math.imul(t ^ (t >>> 15), t | 1) >>> 0
    t = (t ^ (t + Math.imul(t ^ (t >>> 7), t | 61))) >>> 0
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296
  }

  tell(kind, x, y, extra) { this.events.push({ kind, x, y, ...extra }) }

  place(item) {
    const hard = this.stage.corruption
    if (item.kind === 'gate') this.gates.push({ y: item.at, left: item.left, right: item.right, taken: 0 })
    else if (item.kind === 'wall') this.walls.push({ y: item.at, hp: item.hp * hard, maxHp: item.hp * hard })
    else if (item.kind === 'cords') {
      for (let i = 0; i < item.count; i++) this.cords.push({ y: item.at + i * CONFIG.cord.gap, bite: CONFIG.cord.bite, isCut: false })
    } else if (item.kind === 'imps') {
      const count = Math.round(item.count * hard)
      for (let i = 0; i < count; i++) {
        const row = Math.floor(i / 6)
        this.addEnemy('imp', clamp(item.x + (i % 6 - 2.5) * 26 + (this.random() - 0.5) * 12, -135, 135), item.at + row * 24 + this.random() * 10)
      }
    } else {
      for (const x of item.xs) this.addEnemy(item.kind === 'brutes' ? 'brute' : 'hexer', x, item.at)
    }
  }

  addEnemy(kind, x, y) {
    const hp = CONFIG[kind].hp * this.stage.corruption
    this.enemies.push({ id: this.nextId++, kind, x, y, hp, maxHp: hp, wait: CONFIG[kind].cooldown * (0.4 + 0.6 * this.random()), warn: 0, isAwake: false })
  }

  get count() { return this.spirits.length }
  get spacing() { return CONFIG.swarm.gathered + (CONFIG.swarm.spread - CONFIG.swarm.gathered) * this.spread }
  get radius() { return this.spacing * Math.sqrt(this.count) + CONFIG.swarm.bodies }
  get linkSeconds() { return CONFIG.link.seconds * (1 + UPGRADES.link.step * this.levels.link) }
  get soulsPerSpirit() { return CONFIG.soul.perSpirit * (1 - UPGRADES.harvest.step * this.levels.harvest) }
  get litObelisks() { return this.obelisks.filter(o => o.isLit).length }
  get share() { return Math.min(1, this.y / this.arena) * 0.7 + 0.1 * this.litObelisks }
  get starCount() { return this.phase !== 'won' ? 0 : 1 + CONFIG.stars.filter(least => this.count >= least).length }

  grow(amount, x, y) {
    let added = 0
    while (added < amount && this.count < CONFIG.swarm.cap) {
      this.spirits.push({ id: this.nextId++, x: x + (this.random() - 0.5) * 8, y: y + (this.random() - 0.5) * 8, wait: this.random() * CONFIG.swarm.cooldown, armor: this.form === 'earth' ? 1 : 0 })
      added++
    }
    this.peak = Math.max(this.peak, this.count)
    return added
  }

  /// Moves on by one step. `dx` and `dy` are how far the finger went since the last one, in path units.
  advance(dx, dy, isHeld) {
    this.events = []
    if (this.phase === 'won' || this.phase === 'lost') return
    const dt = CONFIG.step
    this.time += dt
    this.calm = Math.max(0, this.calm - dt)
    this.isHeld = isHeld
    this.spread = clamp(this.spread + (isHeld ? -1 : 1) * CONFIG.swarm.change * dt, 0, 1)
    this.move(dx, dy, dt)
    this.follow(dt)
    this.passGates()
    this.updateLink(dt)
    this.crossCords()
    this.attack(dt)
    this.moveEnemies(dt)
    this.updateBlasts(dt)
    if (this.phase === 'ritual') this.updateRitual(dt)
    this.harvest(dt)
    this.mendArmor(dt)
    this.bury()
    if (this.count === 0 && this.phase !== 'won') {
      this.phase = 'lost'
      this.tell('lost', this.x, this.y)
    }
  }

  // MARK: Moving

  move(dx, dy, dt) {
    const c = CONFIG.swarm, edge = CONFIG.lane - c.edge
    this.targetX = clamp(this.targetX + dx, -edge, edge)
    const most = (this.phase === 'ritual' ? c.arenaSteer : c.steer) * dt
    this.x += clamp(this.targetX - this.x, -most, most)
    if (this.phase === 'ritual') {
      this.targetY = clamp(this.targetY + dy, this.arena, this.arena + CONFIG.ritual.depth)
      this.y += clamp(this.targetY - this.y, -most, most)
      return
    }
    const front = Math.min(this.radius, 70) * 0.8
    let speed = c.walk * (this.form === 'air' ? CONFIG.form.airWalk : 1)
    let limit = Infinity, isBusy = false
    for (const wall of this.walls) if (wall.hp > 0 && wall.y > this.y) limit = Math.min(limit, wall.y - CONFIG.wall.thick - front)
    for (const enemy of this.enemies) {
      if (enemy.y > this.y && enemy.y - this.y < front + 70 && enemy.isAwake) isBusy = true
      if (enemy.kind === 'brute' && enemy.y > this.y && Math.abs(enemy.x - this.x) < Math.min(this.radius, 80) * 0.6 + CONFIG.brute.radius) {
        limit = Math.min(limit, enemy.y - CONFIG.brute.radius - front * 0.8)
      }
    }
    if (isBusy) speed *= c.busyWalk
    this.y = Math.max(this.y, Math.min(this.y + speed * dt, limit))
    if (this.y >= this.arena) {
      this.phase = 'ritual'
      this.y = this.arena
      this.targetY = this.arena + 20
      this.tell('ritual', 0, this.arena)
    }
  }

  follow(dt) {
    const pull = Math.min(1, CONFIG.swarm.follow * dt), spacing = this.spacing, edge = CONFIG.lane - 4
    for (let i = 0; i < this.count; i++) {
      const spirit = this.spirits[i]
      spirit.x += (clamp(this.x + SLOTS[i][0] * spacing, -edge, edge) - spirit.x) * pull
      spirit.y += (this.y + SLOTS[i][1] * spacing * 0.9 - spirit.y) * pull
    }
  }

  passGates() {
    for (const gate of this.gates) {
      if (gate.taken !== 0 || gate.y > this.y) continue
      gate.taken = this.x < 0 ? -1 : 1
      this.shift(gate.taken < 0 ? gate.left : gate.right)
    }
  }

  /// The same form again makes it stronger. Another form starts at its first level.
  shift(form) {
    const c = CONFIG.form
    this.level = this.form === form ? Math.min(c.maxLevel, this.level + 1) : 1
    this.form = form
    for (const spirit of this.spirits) spirit.armor = form === 'earth' ? (this.level > 1 ? 2 : 1) : 0
    const gift = form === 'air' ? c.airGift + Math.floor(this.count * c.airShare) : c.gift
    const added = this.grow(gift, this.x, this.y)
    this.tell('shift', this.x, this.y, { form, level: this.level, added })
  }

  // MARK: Spirit Link

  updateLink(dt) {
    const c = CONFIG.link, radius = this.radius
    let isNear = this.cords.some(cord => !cord.isCut && cord.y > this.y - radius && cord.y - this.y < radius + c.sight)
    if (!isNear) isNear = this.enemies.some(e => e.isAwake && this.isWithin(e, radius + c.reach + CONFIG[e.kind].radius))
    const isReady = this.isHeld && this.spread < 0.4 && this.count >= c.least && this.energy > (this.isLinked ? 0 : c.ignite)
    const was = this.isLinked
    this.isLinked = isNear && isReady
    if (this.isLinked && !was) this.tell('link', this.x, this.y)
    if (!this.isLinked) {
      this.energy = Math.min(1, this.energy + dt / (this.spread > 0.5 ? c.restSpread : c.restGathered))
      return
    }
    this.energy = Math.max(0, this.energy - dt / this.linkSeconds)
    const damage = (c.damage + c.perSpirit * this.count) * (this.form === 'lightning' ? c.bolt : 1) * dt
    for (const enemy of this.enemies) {
      if (enemy.isAwake && this.isWithin(enemy, radius + c.reach + CONFIG[enemy.kind].radius)) enemy.hp -= damage
    }
  }

  isWithin(thing, reach) {
    const dx = thing.x - this.x, dy = thing.y - this.y
    return dx * dx + dy * dy < reach * reach
  }

  /// A linked swarm cuts the roots. Any other swarm pays with spirits until the root tears.
  crossCords() {
    for (const cord of this.cords) {
      if (cord.isCut || cord.y - this.y > this.radius + 10) continue
      if (this.isLinked) {
        cord.isCut = true
        this.soulsAt(this.x, cord.y, 2)
        this.tell('cut', this.x, cord.y)
        continue
      }
      for (let i = this.count - 1; i >= 0 && cord.bite > 0; i--) {
        if (this.spirits[i].y < cord.y) continue
        cord.bite--
        this.hurt(i, false)
      }
      if (cord.bite <= 0) {
        cord.isCut = true
        this.tell('tear', this.x, cord.y)
      }
    }
  }

  // MARK: Fighting

  attack(dt) {
    const c = CONFIG.swarm, f = CONFIG.form
    const pause = c.cooldown * (this.form === 'air' ? f.airCooldown : 1)
    const power = c.damage * (1 + f.power * Math.max(0, this.level - 1))
    const wall = this.walls.find(one => one.hp > 0 && one.y > this.y - 40)
    const isOpen = this.phase === 'ritual' && this.litObelisks === this.obelisks.length
    for (const spirit of this.spirits) {
      spirit.wait -= dt
      if (spirit.wait > 0) continue
      let best = null, near = c.range
      for (const enemy of this.enemies) {
        if (enemy.hp <= 0) continue
        const dx = enemy.x - spirit.x, dy = enemy.y - spirit.y
        const reach = near + CONFIG[enemy.kind].radius
        if (dx > reach || dx < -reach || dy > reach || dy < -reach) continue
        const gap = Math.sqrt(dx * dx + dy * dy) - CONFIG[enemy.kind].radius
        if (gap < near) { near = gap; best = enemy }
      }
      if (best) {
        this.strike(best, power, spirit)
        spirit.wait = pause
      } else if (wall && wall.y - spirit.y < c.range + CONFIG.wall.thick) {
        wall.hp -= power * (this.form === 'fire' ? f.fireWall : 1)
        this.tell('hit', spirit.x, wall.y - 8, { from: [spirit.x, spirit.y], wall: true })
        spirit.wait = pause
        if (wall.hp <= 0) {
          this.soulsAt(this.x, wall.y, CONFIG.wall.souls)
          this.tell('wall', 0, wall.y)
          return
        }
      } else if (isOpen) {
        const dx = this.shrine.x - spirit.x, dy = this.shrine.y - spirit.y
        if (Math.sqrt(dx * dx + dy * dy) < CONFIG.ritual.shrineRadius + CONFIG.ritual.leap) {
          this.shrine.hp -= power
          this.tell('hit', this.shrine.x + (spirit.x - this.shrine.x) * 0.4, this.shrine.y - 20, { from: [spirit.x, spirit.y] })
          spirit.wait = pause
        }
      }
    }
  }

  strike(enemy, power, spirit) {
    const f = CONFIG.form
    this.tell('hit', enemy.x, enemy.y, { from: [spirit.x, spirit.y] })
    enemy.hp -= power * (this.form === 'earth' && enemy.kind === 'brute' ? f.earthBrute : 1)
    enemy.isAwake = true
    if (this.form === 'earth') enemy.y += f.earthPush * (enemy.kind === 'brute' ? 0.12 : 1)
    if (this.form === 'fire') {
      const reach = f.fireRadius + f.fireRadiusStep * this.level
      for (const other of this.enemies) {
        if (other === enemy) continue
        const dx = other.x - enemy.x, dy = other.y - enemy.y
        if (dx * dx + dy * dy < reach * reach) other.hp -= power * f.fireSplash
      }
    }
    if (this.form === 'lightning') {
      const struck = [enemy]
      let last = enemy
      for (let jump = 0; jump < f.boltJumps + this.level - 1; jump++) {
        let next = null, near = f.boltReach * f.boltReach
        for (const other of this.enemies) {
          if (other.hp <= 0 || struck.includes(other)) continue
          const dx = other.x - last.x, dy = other.y - last.y, gap = dx * dx + dy * dy
          if (gap < near) { near = gap; next = other }
        }
        if (!next) break
        next.hp -= power * f.boltShare
        this.tell('bolt', next.x, next.y, { from: [last.x, last.y] })
        struck.push(next)
        last = next
      }
    }
  }

  /// Armor takes the hit first, and air sometimes slips away from a blast.
  hurt(index, isBlast) {
    if (this.calm > 0) return
    const spirit = this.spirits[index]
    if (spirit.armor > 0) {
      spirit.armor--
      this.tell('block', spirit.x, spirit.y)
      return
    }
    if (isBlast && this.form === 'air' && this.random() < CONFIG.form.airDodge) return
    this.tell('fade', spirit.x, spirit.y)
    this.lost++
    const last = this.spirits.pop()
    if (last !== spirit) this.spirits[index] = last
  }

  moveEnemies(dt) {
    for (const enemy of this.enemies) {
      const c = CONFIG[enemy.kind], dx = this.x - enemy.x, dy = this.y - enemy.y
      if (!enemy.isAwake) {
        if (dy > -c.sight) enemy.isAwake = true
        else continue
      }
      enemy.wait -= dt
      const far = Math.sqrt(dx * dx + dy * dy)
      if (enemy.kind === 'imp') {
        if (far > 6) {
          enemy.x += dx / far * c.walk * dt
          enemy.y += dy / far * c.walk * dt
        }
        if (enemy.wait > 0) continue
        const index = this.nearest(enemy.x, enemy.y, c.reach)
        if (index >= 0) {
          enemy.wait = c.cooldown
          this.hurt(index, false)
        }
      } else if (enemy.kind === 'brute') {
        if (enemy.warn > 0) {
          enemy.warn -= dt
          continue
        }
        const gap = far - this.radius - c.radius
        if (gap > 4) {
          enemy.x += dx / far * c.walk * dt
          enemy.y += dy / far * c.walk * dt
        }
        if (enemy.wait <= 0 && gap < c.reach * 0.5) {
          enemy.wait = c.cooldown
          enemy.warn = c.warn
          const step = Math.min(far, c.radius + c.smash * 0.55)
          this.blast(enemy.x + dx / far * step, enemy.y + dy / far * step, c.smash, c.warn, enemy.id)
        }
      } else if (enemy.wait <= 0 && -dy > c.keep && -dy < c.sight) {
        enemy.wait = c.cooldown
        this.blast(this.x, this.y + (this.phase === 'path' ? 20 : 0), c.smash, c.warn, enemy.id)
      }
    }
  }

  nearest(x, y, reach) {
    let index = -1, near = reach * reach
    for (let i = 0; i < this.count; i++) {
      const dx = this.spirits[i].x - x, dy = this.spirits[i].y - y, gap = dx * dx + dy * dy
      if (gap < near) { near = gap; index = i }
    }
    return index
  }

  /// A blast shows where it will land. `by` is the enemy that casts it: it fails when that one falls first.
  blast(x, y, radius, warn, by) {
    this.blasts.push({ id: this.nextId++, x, y, radius, left: warn, warn, by })
    this.tell('warn', x, y)
  }

  updateBlasts(dt) {
    for (const blast of this.blasts) {
      blast.left -= dt
      if (blast.by > 0 && !this.enemies.some(e => e.id === blast.by && e.hp > 0)) {
        blast.left = -1
        continue
      }
      if (blast.left > 0) continue
      this.tell('blast', blast.x, blast.y, { radius: blast.radius })
      let left = CONFIG.blast.most
      for (let i = this.count - 1; i >= 0 && left > 0; i--) {
        const dx = this.spirits[i].x - blast.x, dy = this.spirits[i].y - blast.y
        if (dx * dx + dy * dy >= blast.radius * blast.radius) continue
        left--
        this.hurt(i, true)
      }
    }
    this.blasts = this.blasts.filter(blast => blast.left > 0)
  }

  // MARK: Ritual

  updateRitual(dt) {
    const c = CONFIG.ritual, lit = this.litObelisks, isOpen = lit === this.obelisks.length
    this.waveIn -= dt
    if (this.waveIn <= 0) {
      this.waveIn = c.wave
      this.waves++
      const count = Math.round((this.stage.wave + Math.floor(this.waves / 3)) * Math.sqrt(this.stage.corruption))
      for (let i = 0; i < count; i++) {
        const side = i % 2 === 0 ? -1 : 1
        this.addEnemy('imp', side * (70 + this.random() * 60), this.shrine.y - 30 + this.random() * 40)
        this.enemies[this.enemies.length - 1].isAwake = true
      }
    }
    this.castIn -= dt
    if (this.castIn <= 0) {
      this.castIn = c.cast
      this.blast(this.x, this.y, c.smash, c.warn, 0)
      if (this.stage.number > 4 && this.waves % 2 === 0) this.blast(clamp(this.x + (this.random() - 0.5) * 170, -120, 120), this.y + (this.random() - 0.5) * 120, c.smash, c.warn + 0.25, 0)
    }
    if (!isOpen) {
      for (const obelisk of this.obelisks) {
        if (obelisk.isLit || !this.isWithin(obelisk, c.circle)) continue
        obelisk.charge += (c.rate + c.perSpirit * this.count) * (obelisk.form === this.form ? c.match : 1) * dt
        if (obelisk.charge < c.need) continue
        obelisk.charge = c.need
        obelisk.isLit = true
        this.tell('obelisk', obelisk.x, obelisk.y, { form: obelisk.form })
        // Its light throws back everything that is close.
        for (const enemy of this.enemies) {
          const dx = enemy.x - obelisk.x, dy = enemy.y - obelisk.y
          if (dx * dx + dy * dy < c.burst * c.burst) enemy.hp -= 6
        }
        if (this.litObelisks === this.obelisks.length) {
          this.castIn = c.stun
          this.tell('open', this.shrine.x, this.shrine.y)
        }
        break
      }
    }
    if (this.shrine.hp <= 0) {
      this.phase = 'won'
      this.blasts = []
      this.tell('won', this.shrine.x, this.shrine.y)
    }
  }

  // MARK: Soul Harvest

  soulsAt(x, y, amount) {
    for (let i = 0; i < amount; i++) {
      this.souls.push({ id: this.nextId++, x: clamp(x + (this.random() - 0.5) * CONFIG.soul.drift, -145, 145), y: y + (this.random() - 0.5) * CONFIG.soul.drift, age: 0, isCaught: false })
    }
  }

  harvest(dt) {
    const c = CONFIG.soul, reach = this.radius + c.pullGathered + (c.pullSpread - c.pullGathered) * this.spread
    let isAny = false
    for (const soul of this.souls) {
      soul.age += dt
      const dx = this.x - soul.x, dy = this.y - soul.y, far = Math.sqrt(dx * dx + dy * dy)
      if (soul.age > 0.25 && far < reach) soul.isCaught = true
      if (!soul.isCaught) continue
      const step = c.speed * dt
      if (far > step + 8) {
        soul.x += dx / far * step
        soul.y += dy / far * step
        continue
      }
      soul.age = 99
      isAny = true
      this.harvested++
      this.soulBank++
      if (this.soulBank >= this.soulsPerSpirit) {
        this.soulBank -= this.soulsPerSpirit
        if (this.grow(1, this.x, this.y) > 0) this.tell('born', this.x, this.y)
      }
    }
    if (isAny) this.tell('soul', this.x, this.y)
    this.souls = this.souls.filter(soul => soul.age < c.life)
  }

  mendArmor(dt) {
    if (this.form !== 'earth') return
    this.mend += dt
    if (this.mend < CONFIG.form.earthMend / this.level) return
    this.mend = 0
    for (const spirit of this.spirits) spirit.armor = Math.max(spirit.armor, 1)
  }

  bury() {
    const behind = this.y - this.radius - 130
    let isAny = false
    for (const enemy of this.enemies) {
      if (enemy.hp <= 0) {
        isAny = true
        this.soulsAt(enemy.x, enemy.y, CONFIG[enemy.kind].souls)
        this.tell('kill', enemy.x, enemy.y, { enemy: enemy.kind })
      } else if (enemy.y < behind) isAny = true
    }
    if (isAny) this.enemies = this.enemies.filter(enemy => enemy.hp > 0 && enemy.y >= behind)
  }

  // MARK: A second chance

  revive() {
    if (this.phase !== 'lost' || this.wasRevived) return
    this.wasRevived = true
    this.phase = this.y >= this.arena ? 'ritual' : 'path'
    this.blasts = []
    this.calm = CONFIG.swarm.reviveCalm
    this.energy = 1
    // Whatever stood closest is thrown away from the new swarm.
    for (const enemy of this.enemies) if (enemy.kind === 'imp' && this.isWithin(enemy, 120)) enemy.hp = 0
    this.grow(CONFIG.swarm.revive, this.x, this.y)
  }
}

/// A simple player for the tests and the demo. Sources/App/DemoPilot.swift plays in the same way.
class Pilot {
  /// `skill` 1 reads the path, 0 walks straight on without gathering.
  constructor(skill = 1) { this.skill = skill }

  /// The form that helps most until the next gate.
  static worth(swarm, form, from) {
    const next = swarm.gates.find(gate => gate.y > from)
    const until = next ? next.y : swarm.arena + 1
    let worth = form === swarm.form ? 3 : 0
    if (form === 'air') worth += 4
    for (const wall of swarm.walls) if (wall.y > from && wall.y < until && form === 'fire') worth += 9
    for (const enemy of swarm.enemies) {
      if (enemy.y <= from || enemy.y >= until) continue
      if (enemy.kind === 'imp') worth += form === 'lightning' ? 0.6 : form === 'fire' ? 0.45 : 0
      if (enemy.kind === 'brute' && form === 'earth') worth += 6
      if (enemy.kind === 'hexer' && form === 'air') worth += 2
    }
    return worth
  }

  decide(swarm) {
    let goalX = 0, goalY = swarm.y, isHeld = false
    const gate = swarm.gates.find(one => one.taken === 0)
    if (this.skill > 0) {
      if (swarm.phase === 'path') {
        if (gate && gate.y - swarm.y < 260) {
          goalX = Pilot.worth(swarm, gate.left, gate.y) >= Pilot.worth(swarm, gate.right, gate.y) ? -70 : 70
        }
        isHeld = swarm.cords.some(cord => !cord.isCut && cord.y - swarm.y > -20 && cord.y - swarm.y < swarm.radius + 130)
        if (!isHeld && swarm.energy > (swarm.isHeld ? 0.35 : 0.8)) {
          const near = swarm.enemies.filter(e => e.isAwake && swarm.isWithin(e, swarm.radius + 45)).length
          const cordsAhead = swarm.cords.some(cord => !cord.isCut && cord.y - swarm.y < 420 && cord.y > swarm.y)
          isHeld = near >= 3 && !cordsAhead
        }
      } else {
        const next = swarm.obelisks.filter(o => !o.isLit).sort((a, b) => (b.form === swarm.form) - (a.form === swarm.form))[0]
        goalX = next ? next.x : swarm.shrine.x
        goalY = next ? next.y : swarm.shrine.y - 110
        isHeld = swarm.energy > (swarm.isHeld ? 0.1 : 0.8) && swarm.enemies.filter(e => swarm.isWithin(e, swarm.radius + 40)).length >= 3
      }
      const danger = swarm.blasts.find(b => b.left < 0.8 && swarm.isWithin(b, b.radius + 25))
      if (danger && !(gate && gate.y - swarm.y < 60)) {
        goalX = danger.x > 0 ? danger.x - 95 : danger.x + 95
        isHeld = true
      }
    }
    const most = 5
    return { dx: clamp(goalX - swarm.targetX, -most, most), dy: swarm.phase === 'ritual' ? clamp(goalY - swarm.targetY, -most, most) : 0, isHeld }
  }
}

if (typeof module !== 'undefined') module.exports = { CONFIG, UPGRADES, STAGES, FORMS, Swarm, Pilot, stageOf, upgradeCost, essenceFor, clamp }
