// The rules of the game, without any drawing. Sources/Core and Sources/Config hold the same rules and numbers in Swift.
// Units: the path is 300 wide, from -150 to 150. y grows in walking direction. Times are in seconds.
const FORMS = ['air', 'fire', 'earth', 'lightning']

const CONFIG = {
  step: 1 / 60,
  lane: 150,
  swarm: {
    // `walk` is the pace of a fight. With nothing close ahead the swarm runs at `travel`, and the paths are `stretch` times as long as their plans.
    // A run that begins at a later cycle has `head` more spirits for each cycle it skips, up to `mostHead`.
    start: 20, head: 6, mostHead: 30, cap: 120, walk: 100, busyWalk: 0.55, travel: 195, mostTravel: 250, thrust: 420, near: 60, far: 170, behind: 120, stretch: 1.5, steer: 620, follow: 11,
    gathered: 7.6, spread: 13.5, change: 4.5, bodies: 7, edge: 14,
    // Samurai and crowds hold the swarm for a moment, and meanwhile the spirits in the last row reach them too.
    hold: 0.9, holdCrowd: 0.4, crowd: 6, meet: 60, holdReach: 40,
    range: 46, cooldown: 0.55, damage: 1, patience: 4, fury: 0.3, revive: 24, reviveCalm: 2.5
  },
  form: {
    maxLevel: 3, power: 0.2, gift: 3,
    airGift: 5, airShare: 0.1, airWalk: 1.18, airCooldown: 0.82, airDodge: 0.35,
    fireWall: 2.5, earthPush: 3, earthBrute: 1.8
  },
  // The great attack that the whole swarm makes together, another one in each form.
  // It comes every `every` seconds, once something is within `sight` of the edge. Its damage grows with the swarm.
  power: {
    first: 0.3,
    // Air: a wide crescent of wind that flies ahead and cuts through whole rows.
    air: { every: 1.6, sight: 210, damage: 1.5, perSpirit: 0.03, wall: 2, speed: 430, range: 330, half: 84, halfStep: 12 },
    // Fire: an ember in a high arc. It bursts where it lands and leaves burning ground.
    fire: { every: 1.15, sight: 150, damage: 3, perSpirit: 0.07, wall: 6, flight: 0.45, radius: 54, radiusStep: 8, burn: 4.5, burnSeconds: 2.2 },
    // Earth: a ring of stone around the swarm. It throws shadows back, breaks raised arms and spells, also those of the shrine, and renews the armor.
    earth: { every: 4.4, sight: 40, damage: 1.8, perSpirit: 0.03, wall: 3, reach: 62, reachStep: 8, push: 44, heavy: 0.2, brute: 3 },
    // Lightning: one bolt that leaps from foe to foe and holds each of them for a moment.
    lightning: { every: 1.2, sight: 130, damage: 3.2, perSpirit: 0.055, wall: 3, jumps: 5, leap: 100, keep: 0.88, hold: 0.8 }
  },
  // What a gate does at once, to the swarm and to everything up to `reach` ahead. `rush` seconds at `speed` times the pace;
  // `wide` and `long` throw the spirits apart or together before they find their places again.
  answer: {
    reach: 440, keep: 0.9, heavy: 0.3,
    // Air: the swarm shoots ahead in a long arrow and blows the shadows back and aside.
    air: { rush: 0.45, speed: 2.2, wide: 0.65, long: 1.7, push: 460, side: 260, wall: 4 },
    // Fire: the swarm bursts apart and throws three embers.
    fire: { rush: 0.3, speed: 1.3, wide: 1.6, long: 1.5, damage: 2.4 },
    // Earth: the swarm lands as one block. The ground breaks up ahead, which throws shadows back and cracks planks.
    earth: { rush: 0.28, speed: 0.15, wide: 0.5, long: 0.5, push: 260, damage: 1, wall: 14 },
    // Lightning: the spirits jump apart in a zigzag, and everything ahead stands still.
    lightning: { rush: 0.16, speed: 3, wide: 1, long: 1, zigzag: 34, damage: 1, wall: 6, hold: 1.2, bolts: 7 }
  },
  link: { least: 10, ignite: 0.2, seconds: 3.6, restGathered: 9, restSpread: 3.6, reach: 20, sight: 55, damage: 3.5, perSpirit: 0.06, bolt: 1.5 },
  // A blast takes at most this many spirits, and of a small swarm only this share.
  blast: { most: 14, share: 0.3 },
  soul: { perSpirit: 1.7, pullGathered: 26, pullSpread: 88, speed: 330, life: 7, drift: 34 },
  imp: { hp: 3, radius: 11, walk: 62, sight: 330, reach: 15, cooldown: 0.9, souls: 1 },
  brute: { hp: 62, radius: 27, walk: 20, sight: 330, reach: 62, cooldown: 2.5, warn: 0.85, smash: 50, souls: 9 },
  hexer: { hp: 9, radius: 14, walk: 0, sight: 400, keep: 60, cooldown: 2.9, warn: 1.05, smash: 40, souls: 3 },
  wall: { thick: 16, souls: 6 },
  cord: { gap: 44, bite: 5 },
  ritual: {
    shrineY: 300, sealY: 200, charge: 190, leap: 130, seconds: 24, more: 10, cracks: 3, souls: 8, burst: 150,
    fire: 1.2, earth: 1.25, fair: 45, leastShare: 0.62, mostShare: 1.6, late: 8, lastPush: 2.2, linked: 6, power: 7, wave: 4.2, cast: 3.1, warn: 1.15, smash: 42, pause: 2.2
  },
  growth: 0.25,
  // A broken seal is not the end: the swarm bursts through the shrine and is on the next path at once.
  // `heat` counts the broken seals of this run and the five paths that were all walked before. It makes everything harder.
  cycle: {
    burst: 1.2, calm: 0.8, beyond: 60, gift: 6, multiplier: 0.5, mostMultiplier: 5,
    hard: 0.14, crowd: 1.6, pace: 0.05, mostPace: 1.35, seconds: 1, leastSeconds: 18, bite: 1, mostBite: 9, blast: 0.16, blastStep: 0.02, mostBlast: 0.3,
    // Behind every second gate one side takes a part of the swarm and gives one level more.
    toll: 0.2, thirdBrute: 2, souls: 0.3, large: 40, largeStep: 12
  },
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
    id: 1, length: 2360, shrine: 1600, wave: 3,
    items: [
      // The first gate comes within two seconds, and its answer hits the first shadows.
      { at: 190, kind: 'gate', left: 'lightning', right: 'fire' },
      { at: 370, kind: 'imps', count: 8, x: 0 },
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
    id: 2, length: 2730, shrine: 1900, wave: 4,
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
    id: 3, length: 3040, shrine: 2150, wave: 4,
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
    id: 4, length: 3300, shrine: 2400, wave: 4,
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
    id: 5, length: 3720, shrine: 2250, wave: 4,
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

/// The multiplier of a run grows with every broken seal.
function essenceFor(number, won, survivors, share, isFirst, multiplier = 1) {
  if (!won) return Math.floor((4 + 16 * share) * multiplier)
  return Math.floor((15 + 4 * Math.min(number, 20) + Math.floor(survivors / 2)) * multiplier) + (isFirst ? 40 : 0)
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
    this.phase = 'path' // path, ritual, burst, lost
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
    this.calm = 0
    this.powerIn = 0
    this.gusts = []
    this.embers = []
    this.fires = []
    this.rush = 0
    this.rushBy = 1
    this.blocked = 0
    this.flow = CONFIG.swarm.travel
    this.hold = 0
    this.harvested = 0
    this.lost = 0
    this.peak = 0
    this.wasRevived = false
    this.nextId = 1
    this.events = []
    this.depth = 0
    this.multiplier = 1
    this.broken = []
    this.passed = null
    this.burstLeft = this.burstSpeed = 0
    this.origin = 0
    this.grow(CONFIG.swarm.start + Math.min(CONFIG.swarm.mostHead, CONFIG.swarm.head * (number - 1)) + UPGRADES.start.step * levels.start, 0, 0)
    this.open()
  }

  /// Lays out the path of the stage from `origin` on.
  open() {
    const c = CONFIG.cycle, r = CONFIG.ritual
    this.hard = this.stage.corruption * (1 + c.hard * this.depth)
    this.heat = this.depth + Math.floor((this.stage.number - 1) / STAGES.length)
    this.pace = Math.min(c.mostPace, 1 + c.pace * this.heat)
    this.gates = []
    this.cords = []
    this.walls = []
    this.arena = this.origin + this.stage.length * CONFIG.swarm.stretch
    const shrineHp = this.stage.shrine * Math.sqrt(this.hard)
    this.shrine = { x: 0, y: this.arena + r.shrineY, hp: shrineHp, maxHp: shrineHp }
    this.sealY = this.arena + r.sealY
    this.timeLeft = Math.max(c.leastSeconds, r.seconds - c.seconds * this.heat)
    this.cracks = 0
    this.waveIn = 0.4
    this.castIn = 2.4
    this.waves = 0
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
    const c = CONFIG.cycle, hard = this.hard, y = this.origin + item.at * CONFIG.swarm.stretch
    if (item.kind === 'gate') {
      let { left, right } = item, risk = 0
      if (this.heat > 0) {
        // The known paths come back with other gates.
        const one = Math.floor(this.random() * 4), step = 1 + Math.floor(this.random() * 3)
        left = FORMS[one]
        right = FORMS[(one + step) % 4]
        if (this.gates.length % 2 === 1) risk = this.random() < 0.5 ? -1 : 1
      }
      this.gates.push({ y, left, right, risk, taken: 0 })
    } else if (item.kind === 'wall') {
      const hp = item.hp * Math.sqrt(hard)
      this.walls.push({ y, hp, maxHp: hp })
    } else if (item.kind === 'cords') {
      const bite = Math.min(c.mostBite, CONFIG.cord.bite + c.bite * this.heat)
      for (let i = 0; i < item.count; i++) this.cords.push({ y: y + i * CONFIG.cord.gap, bite, isCut: false })
    } else if (item.kind === 'imps') {
      const count = Math.round(item.count * Math.min(c.crowd, hard))
      for (let i = 0; i < count; i++) {
        const row = Math.floor(i / 6)
        this.addEnemy('imp', clamp(item.x + (i % 6 - 2.5) * 26 + (this.random() - 0.5) * 12, -135, 135), y + row * 24 + this.random() * 10)
      }
    } else if (item.kind === 'brutes') {
      const xs = [...item.xs]
      if (this.heat >= c.thirdBrute && xs.length < 3) xs.push(xs.length === 2 ? 0 : xs[0] < 0 ? 75 : -75)
      for (const x of xs) {
        this.addEnemy('brute', x, y)
        // Whoever stands alone or in the middle leads the others. It only looks different.
        this.enemies.at(-1).isChief = xs.length === 1 || x === 0
      }
    } else for (const x of item.xs) this.addEnemy('hexer', x, y)
  }

  addEnemy(kind, x, y) {
    const hp = CONFIG[kind].hp * this.hard
    this.enemies.push({ id: this.nextId++, kind, x, y, hp, maxHp: hp, wait: CONFIG[kind].cooldown * (0.4 + 0.6 * this.random()), warn: 0, held: 0, slideX: 0, slideY: 0, isAwake: false, isMet: false })
  }

  get count() { return this.spirits.length }
  get spacing() { return CONFIG.swarm.gathered + (CONFIG.swarm.spread - CONFIG.swarm.gathered) * this.spread }
  get radius() { return this.spacing * Math.sqrt(this.count) + CONFIG.swarm.bodies }
  get linkSeconds() { return CONFIG.link.seconds * (1 + UPGRADES.link.step * this.levels.link) }
  /// A new spirit costs more sparks on later paths and in a large swarm, so losses there really hurt.
  get soulsPerSpirit() {
    const c = CONFIG.cycle, large = Math.max(0, this.count - c.large) / c.largeStep
    return CONFIG.soul.perSpirit * (1 - UPGRADES.harvest.step * this.levels.harvest) * (1 + c.souls * this.heat + large)
  }
  get front() { return Math.min(this.radius, 70) * 0.8 }
  get way() { return clamp((this.y - this.origin) / (this.arena - this.origin), 0, 1) }
  get share() { return this.way * 0.7 + 0.3 * (1 - Math.max(0, this.shrine.hp) / this.shrine.maxHp) }
  get starCount() { return 1 + CONFIG.stars.filter(least => this.count >= least).length }

  grow(amount, x, y) {
    let added = 0
    while (added < amount && this.count < CONFIG.swarm.cap) {
      this.spirits.push({ id: this.nextId++, x: x + (this.random() - 0.5) * 8, y: y + (this.random() - 0.5) * 8, wait: this.random() * CONFIG.swarm.cooldown, armor: this.form === 'earth' ? 1 : 0 })
      added++
    }
    this.peak = Math.max(this.peak, this.count)
    return added
  }

  /// Moves on by one step. `dx` is how far the finger went sideways since the last one, in path units.
  advance(dx, isHeld) {
    this.events = []
    if (this.phase === 'lost') return
    const dt = CONFIG.step
    this.time += dt
    this.calm = Math.max(0, this.calm - dt)
    this.isHeld = isHeld
    this.spread = clamp(this.spread + (isHeld ? -1 : 1) * CONFIG.swarm.change * dt, 0, 1)
    this.move(dx, dt)
    this.follow(dt)
    this.passGates()
    this.updateLink(dt)
    this.crossCords()
    this.attack(dt)
    this.usePower(dt)
    this.movePowers(dt)
    this.moveEnemies(dt)
    this.updateBlasts(dt)
    if (this.phase === 'ritual') this.updateRitual(dt)
    this.harvest(dt)
    this.bury()
    if (this.count === 0) {
      this.phase = 'lost'
      this.tell('lost', this.x, this.y)
    }
  }

  // MARK: Moving

  move(dx, dt) {
    const c = CONFIG.swarm, edge = CONFIG.lane - c.edge
    this.targetX = clamp(this.targetX + dx, -edge, edge)
    const most = c.steer * dt
    this.x += clamp(this.targetX - this.x, -most, most)
    const front = this.front
    if (this.phase === 'burst') {
      this.y += this.burstSpeed * dt
      this.burstLeft -= dt
      if (this.burstLeft <= 0) {
        this.phase = 'path'
        this.passed = null
        this.flow = CONFIG.swarm.mostTravel
      }
      return
    }
    if (this.phase === 'ritual') {
      // Nothing stops the last charge before the seal.
      this.y = Math.max(this.y, Math.min(this.y + CONFIG.ritual.charge * dt, this.sealY - front))
      return
    }
    const pace = this.pace * (this.form === 'air' ? CONFIG.form.airWalk : 1)
    let speed = c.walk * pace, limit = Infinity, isBusy = false, gap = Infinity
    for (const wall of this.walls) {
      if (wall.hp <= 0 || wall.y <= this.y) continue
      limit = Math.min(limit, wall.y - CONFIG.wall.thick - front)
      gap = Math.min(gap, wall.y - this.y - front)
    }
    for (const cord of this.cords) if (!cord.isCut) gap = Math.min(gap, cord.y - this.y - front)
    for (const enemy of this.enemies) {
      // Whoever is beside the swarm or just behind it is still in the fight.
      if (enemy.y > this.y - c.behind) gap = Math.min(gap, enemy.y - this.y - front)
      if (enemy.y > this.y && enemy.y - this.y < front + 70 && enemy.isAwake) isBusy = true
      if (enemy.kind === 'brute' && enemy.y > this.y && Math.abs(enemy.x - this.x) < Math.min(this.radius, 80) * 0.6 + CONFIG.brute.radius) {
        limit = Math.min(limit, enemy.y - CONFIG.brute.radius - front * 0.8)
      }
    }
    if (isBusy) speed *= c.busyWalk
    // The bridge rushes by while nothing is close, and the pace of a fight stays what it is.
    speed += Math.max(0, Math.min(c.mostTravel, c.travel * pace) - speed) * clamp((gap - c.near) / (c.far - c.near), 0, 1)
    this.flow = speed = Math.min(speed, this.flow + c.thrust * dt)
    this.meet(front)
    if (this.hold > 0) {
      this.hold -= dt
      speed = 0
    }
    if (this.rush > 0) speed *= this.rushBy
    this.rush = Math.max(0, this.rush - dt)
    const before = this.y
    this.y = Math.max(this.y, Math.min(this.y + speed * dt, limit))
    this.blocked = this.y > before ? 0 : this.blocked + dt
    if (this.y >= this.arena) {
      this.phase = 'ritual'
      this.y = this.arena
      this.blocked = 0
      this.hold = 0
      this.tell('ritual', 0, this.arena)
    }
  }

  /// The first contact with samurai or a crowd holds the swarm for a moment, so nobody is passed without a fight.
  meet(front) {
    const c = CONFIG.swarm
    const isAhead = (enemy, far) => enemy.isAwake && enemy.y > this.y && enemy.y - this.y < front + far
    if (this.hold > 0) {
      // Nobody is left to fight, so nothing holds it any longer.
      if (!this.enemies.some(enemy => isAhead(enemy, c.meet * 2))) this.hold = 0
      return
    }
    const close = this.enemies.filter(enemy => !enemy.isMet && isAhead(enemy, c.meet))
    const isBrute = close.some(enemy => enemy.kind === 'brute')
    if (!isBrute && close.length < c.crowd) return
    this.hold = isBrute ? c.hold : c.holdCrowd
    for (const enemy of this.enemies) if (isAhead(enemy, c.meet * 2)) enemy.isMet = true
    this.tell('clash', this.x, this.y + front)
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
      const isRisky = gate.risk === gate.taken
      if (isRisky) this.pay()
      this.shift(gate.taken < 0 ? gate.left : gate.right, isRisky ? 2 : 1)
    }
  }

  /// The price of a risky gate. No armor helps against it.
  pay() {
    const toll = Math.floor(this.count * CONFIG.cycle.toll)
    for (let i = 0; i < toll; i++) {
      const spirit = this.spirits.pop()
      this.tell('fade', spirit.x, spirit.y)
      this.lost++
    }
  }

  /// The same form again makes it stronger. Another form starts anew.
  shift(form, levels = 1) {
    const c = CONFIG.form
    this.level = Math.min(c.maxLevel, (this.form === form ? this.level : 0) + levels)
    this.form = form
    this.powerIn = CONFIG.power.first
    for (const spirit of this.spirits) spirit.armor = form === 'earth' ? (this.level > 2 ? 2 : 1) : 0
    const gift = form === 'air' ? c.airGift + Math.floor(this.count * c.airShare) : c.gift
    const added = this.grow(gift, this.x, this.y)
    this.tell('shift', this.x, this.y, { form, level: this.level, added })
    this.answer(form)
  }

  /// Every gate answers at once with its own force.
  answer(form) {
    const all = CONFIG.answer, c = all[form], edge = CONFIG.lane - 4
    const foes = this.enemies.filter(e => e.hp > 0 && e.y > this.y && e.y - this.y < all.reach)
    const wall = this.walls.find(one => one.hp > 0 && one.y > this.y && one.y - this.y < all.reach)
    this.rush = c.rush
    this.rushBy = c.speed
    this.spirits.forEach((spirit, i) => {
      const zigzag = form === 'lightning' ? (i % 2 ? c.zigzag : -c.zigzag) : 0
      spirit.x = clamp(this.x + (spirit.x - this.x) * c.wide + zigzag, -edge, edge)
      spirit.y = this.y + (spirit.y - this.y) * c.long
    })
    if (form === 'fire') return this.throwEmbers(foes, wall)
    let fromX = this.x, fromY = this.y + this.radius * 0.6
    foes.forEach((foe, i) => {
      const force = foe.kind === 'imp' ? 1 : all.heavy
      if (form === 'air') foe.slideX = (foe.x < this.x ? -1 : 1) * c.side * force
      if (form !== 'lightning') foe.slideY = c.push * force
      if (form === 'air') return
      foe.hp -= c.damage
      foe.isAwake = true
      if (form === 'earth') {
        foe.warn = 0
        for (const blast of this.blasts) if (blast.by === foe.id) blast.by = -1
        return
      }
      foe.held = c.hold
      if (i >= c.bolts) return
      this.tell('bolt', foe.x, foe.y, { from: [fromX, fromY] })
      fromX = foe.x
      fromY = foe.y
    })
    if (!wall) return
    if (form === 'lightning') this.tell('bolt', this.x, wall.y, { from: [fromX, fromY] })
    this.hitWall(wall, c.wall)
  }

  /// Three embers: at planks, at shadows, or simply ahead.
  throwEmbers(foes, wall) {
    const c = CONFIG.power.fire, fromY = this.y + this.radius * 0.6
    for (let i = 0; i < 3; i++) {
      const foe = foes[Math.floor(i * foes.length / 3)]
      let x = this.x + (i - 1) * 60, y = this.y + (i === 1 ? 210 : 170)
      if (wall && (i === 1 || !foe)) y = wall.y
      else if (foe) { x = foe.x; y = foe.y }
      this.embers.push({ id: this.nextId++, fromX: this.x, fromY, x, y, left: c.flight, radius: c.radius + c.radiusStep * this.level, power: CONFIG.answer.fire.damage })
    }
    this.tell('toss', this.x, fromY)
  }

  // MARK: Spirit Link

  updateLink(dt) {
    const c = CONFIG.link, radius = this.radius
    let isNear = this.cords.some(cord => !cord.isCut && cord.y > this.y - radius && cord.y - this.y < radius + c.sight)
    if (!isNear) isNear = this.enemies.some(e => e.isAwake && this.isWithin(e, radius + c.reach + CONFIG[e.kind].radius))
    const isAtSeal = this.phase === 'ritual' && this.sealY - this.y < radius + c.sight
    if (isAtSeal) isNear = true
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
    if (isAtSeal) this.strikeSeal(damage * CONFIG.ritual.linked)
  }

  isWithin(thing, reach) {
    const dx = thing.x - this.x, dy = thing.y - this.y
    return dx * dx + dy * dy < reach * reach
  }

  /// A linked swarm cuts the spikes. Any other swarm pays with spirits until they break.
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
    // Whoever is held up for long strikes harder and harder, so even a tiny swarm gets on.
    const power = c.damage * (1 + f.power * Math.max(0, this.level - 1)) * (1 + c.fury * Math.max(0, this.blocked - c.patience))
    const wall = this.walls.find(one => one.hp > 0 && one.y > this.y - 40)
    const isRitual = this.phase === 'ritual', reach = CONFIG.ritual.leap
    for (const spirit of this.spirits) {
      spirit.wait -= dt
      if (spirit.wait > 0) continue
      let best = null, near = c.range + (this.hold > 0 ? c.holdReach : 0)
      for (const enemy of this.enemies) {
        if (enemy.hp <= 0) continue
        const dx = enemy.x - spirit.x, dy = enemy.y - spirit.y
        const most = near + CONFIG[enemy.kind].radius
        if (dx > most || dx < -most || dy > most || dy < -most) continue
        const gap = Math.sqrt(dx * dx + dy * dy) - CONFIG[enemy.kind].radius
        if (gap < near) { near = gap; best = enemy }
      }
      if (best) {
        this.strike(best, power, spirit)
        spirit.wait = pause
      } else if (wall && wall.y - spirit.y < c.range + CONFIG.wall.thick) {
        wall.hp -= power * (this.form === 'fire' ? f.fireWall : 1)
        this.tell('hit', spirit.x, wall.y - 8, { from: [spirit.x, spirit.y], on: 'wall' })
        spirit.wait = pause
        if (wall.hp <= 0) {
          this.soulsAt(this.x, wall.y, CONFIG.wall.souls)
          this.tell('wall', 0, wall.y)
          return
        }
      } else if (isRitual && this.sealY - spirit.y < reach) {
        // Every spirit counts here, also the ones in the last row.
        this.strikeSeal(power * (this.form === 'fire' ? CONFIG.ritual.fire : this.form === 'earth' ? CONFIG.ritual.earth : 1))
        this.tell('hit', spirit.x, this.sealY - 6, { from: [spirit.x, spirit.y], on: 'seal' })
        spirit.wait = pause
      }
    }
  }

  strike(enemy, power, spirit) {
    const f = CONFIG.form
    this.tell('hit', enemy.x, enemy.y, { from: [spirit.x, spirit.y], on: enemy.kind })
    enemy.hp -= power * (this.form === 'earth' && enemy.kind === 'brute' ? f.earthBrute : 1)
    enemy.isAwake = true
    if (this.form === 'earth') enemy.y += f.earthPush * (enemy.kind === 'brute' ? 0.12 : 1)
  }

  // MARK: The great attack of each form

  usePower(dt) {
    this.powerIn = Math.max(0, this.powerIn - dt)
    if (!this.form || this.powerIn > 0 || this.count === 0) return
    const c = CONFIG.power[this.form], sight = this.radius + c.sight
    const foe = this.closestFoe(this.x, this.y, sight, this.form === 'earth' ? this.y - 200 : this.y, [])
    const wall = this.walls.find(one => one.hp > 0 && one.y > this.y && one.y - this.y < sight)
    const isSeal = this.phase === 'ritual' && this.sealY - this.y < sight
    if (!foe && !wall && !isSeal) return
    this.powerIn = c.every
    const power = (c.damage + c.perSpirit * this.count) * (1 + CONFIG.form.power * (this.level - 1))
    const edge = this.radius * 0.6
    if (this.form === 'air') {
      const x = foe ? clamp(foe.x, this.x - edge, this.x + edge) : this.x
      this.gusts.push({ id: this.nextId++, x, y: this.y + edge, left: c.range, half: c.half + c.halfStep * this.level, power, struck: [] })
      this.tell('gust', x, this.y + edge)
    } else if (this.form === 'fire') {
      // Planks burn best, so they come first.
      const x = wall || !foe ? this.x : foe.x, y = wall ? wall.y : foe ? foe.y : this.sealY
      this.embers.push({ id: this.nextId++, fromX: this.x, fromY: this.y + edge, x, y, left: c.flight, radius: c.radius + c.radiusStep * this.level, power })
      this.tell('toss', this.x, this.y + edge)
    } else if (this.form === 'earth') this.pulse(power, wall, isSeal)
    else this.chain(foe, power, wall, isSeal)
  }

  closestFoe(x, y, reach, from, struck) {
    let best = null, near = reach * reach
    for (const enemy of this.enemies) {
      if (enemy.hp <= 0 || !enemy.isAwake || enemy.y < from || struck.includes(enemy.id)) continue
      const dx = enemy.x - x, dy = enemy.y - y, gap = dx * dx + dy * dy
      if (gap < near) { near = gap; best = enemy }
    }
    return best
  }

  hitWall(wall, damage) {
    if (wall.hp <= 0) return
    wall.hp -= damage
    if (wall.hp > 0) return
    this.soulsAt(this.x, wall.y, CONFIG.wall.souls)
    this.tell('wall', 0, wall.y)
  }

  pulse(power, wall, isSeal) {
    const c = CONFIG.power.earth, reach = this.radius + c.reach + c.reachStep * this.level
    this.tell('pulse', this.x, this.y, { radius: reach })
    for (const enemy of this.enemies) {
      const most = reach + CONFIG[enemy.kind].radius, dx = enemy.x - this.x, dy = enemy.y - this.y, gap = dx * dx + dy * dy
      if (enemy.hp <= 0 || gap >= most * most) continue
      const far = Math.max(1, Math.sqrt(gap)), push = c.push * (enemy.kind === 'imp' ? 1 : c.heavy)
      enemy.hp -= power * (enemy.kind === 'brute' ? c.brute : 1)
      enemy.isAwake = true
      enemy.x = clamp(enemy.x + dx / far * push, -135, 135)
      enemy.y += dy / far * push
      enemy.warn = 0
      for (const blast of this.blasts) if (blast.by === enemy.id) blast.by = -1
    }
    // The ward also swallows what the shrine casts at the swarm.
    for (const blast of this.blasts) if (blast.by === 0 && this.isWithin(blast, reach)) blast.by = -1
    if (wall && wall.y - this.y < reach + CONFIG.wall.thick) this.hitWall(wall, power * c.wall)
    if (isSeal) this.strikeSeal(power * CONFIG.ritual.power)
    // Every third spirit gets new armor.
    for (let i = 0; i < this.count; i += 3) this.spirits[i].armor = Math.max(this.spirits[i].armor, 1)
  }

  chain(foe, power, wall, isSeal) {
    const c = CONFIG.power.lightning, struck = []
    let next = foe, x = this.x, y = this.y + this.radius * 0.6, strength = power
    this.tell('zap', x, y)
    for (let jump = 0; next && jump < c.jumps + this.level; jump++) {
      next.hp -= strength
      next.held = c.hold
      this.tell('bolt', next.x, next.y, { from: [x, y] })
      struck.push(next.id)
      x = next.x
      y = next.y
      strength *= c.keep
      next = this.closestFoe(x, y, c.leap, this.y - 200, struck)
    }
    // The last leap goes into what blocks the way.
    if (wall) {
      this.tell('bolt', x, wall.y, { from: [x, y] })
      this.hitWall(wall, power * c.wall)
    } else if (isSeal) {
      this.tell('bolt', x, this.sealY, { from: [x, y] })
      this.strikeSeal(power * CONFIG.ritual.power)
    }
  }

  movePowers(dt) {
    // Whoever was thrown slides to a stop.
    for (const enemy of this.enemies) {
      if (enemy.slideX === 0 && enemy.slideY === 0) continue
      enemy.x = clamp(enemy.x + enemy.slideX * dt, -135, 135)
      enemy.y += enemy.slideY * dt
      enemy.slideX = Math.abs(enemy.slideX) < 5 ? 0 : enemy.slideX * CONFIG.answer.keep
      enemy.slideY = enemy.slideY < 5 ? 0 : enemy.slideY * CONFIG.answer.keep
    }
    const air = CONFIG.power.air, fire = CONFIG.power.fire, isRitual = this.phase === 'ritual'
    for (const gust of this.gusts) {
      const step = air.speed * dt
      gust.y += step
      gust.left -= step
      for (const enemy of this.enemies) {
        const radius = CONFIG[enemy.kind].radius
        if (enemy.hp <= 0 || Math.abs(enemy.y - gust.y) > radius + 12 || Math.abs(enemy.x - gust.x) > gust.half + radius) continue
        if (gust.struck.includes(enemy.id)) continue
        gust.struck.push(enemy.id)
        enemy.hp -= gust.power
        enemy.isAwake = true
        this.tell('slice', enemy.x, enemy.y)
      }
      const wall = this.walls.find(one => one.hp > 0 && one.y > this.y && gust.y >= one.y - CONFIG.wall.thick)
      if (wall) {
        gust.left = 0
        this.tell('slice', gust.x, wall.y)
        this.hitWall(wall, gust.power * air.wall)
      } else if (isRitual && gust.y >= this.sealY) {
        gust.left = 0
        this.tell('slice', gust.x, this.sealY)
        this.strikeSeal(gust.power * CONFIG.ritual.power)
      }
    }
    this.gusts = this.gusts.filter(gust => gust.left > 0)
    for (const ember of this.embers) {
      ember.left -= dt
      if (ember.left > 0) continue
      this.tell('burst', ember.x, ember.y, { radius: ember.radius })
      this.fires.push({ id: this.nextId++, x: ember.x, y: ember.y, radius: ember.radius, left: fire.burnSeconds })
      this.scorch(ember.x, ember.y, ember.radius, ember.power)
      for (const wall of this.walls) if (Math.abs(wall.y - ember.y) < ember.radius) this.hitWall(wall, ember.power * fire.wall)
      if (isRitual && Math.abs(this.sealY - ember.y) < ember.radius) this.strikeSeal(ember.power * CONFIG.ritual.power)
    }
    this.embers = this.embers.filter(ember => ember.left > 0)
    for (const flame of this.fires) {
      flame.left -= dt
      this.scorch(flame.x, flame.y, flame.radius, fire.burn * dt)
    }
    this.fires = this.fires.filter(flame => flame.left > 0)
  }

  scorch(x, y, radius, damage) {
    for (const enemy of this.enemies) {
      const reach = radius + CONFIG[enemy.kind].radius * 0.5, dx = enemy.x - x, dy = enemy.y - y
      if (enemy.hp <= 0 || dx * dx + dy * dy >= reach * reach) continue
      enemy.hp -= damage
      enemy.isAwake = true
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
      if (enemy.held > 0) {
        enemy.held -= dt
        continue
      }
      enemy.wait -= dt * this.pace
      const far = Math.sqrt(dx * dx + dy * dy)
      if (enemy.kind === 'imp') {
        if (far > 6) {
          enemy.x += dx / far * c.walk * this.pace * dt
          enemy.y += dy / far * c.walk * this.pace * dt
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
          enemy.x += dx / far * c.walk * this.pace * dt
          enemy.y += dy / far * c.walk * this.pace * dt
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
      // A blast fails when its caster falls, or when the ring of stone broke the spell.
      if (blast.by < 0 || (blast.by > 0 && !this.enemies.some(e => e.id === blast.by && e.hp > 0))) {
        blast.left = -1
        continue
      }
      if (blast.left > 0) continue
      this.tell('blast', blast.x, blast.y, { radius: blast.radius })
      const cycle = CONFIG.cycle
      let left = Math.max(Math.min(CONFIG.blast.most, Math.ceil(this.count * CONFIG.blast.share)), Math.floor(this.count * Math.min(cycle.mostBlast, cycle.blast + cycle.blastStep * this.heat)))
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

  /// One seal, one bar, one clock: it breaks before the time is up, or the run is lost.
  updateRitual(dt) {
    const c = CONFIG.ritual
    this.timeLeft = Math.max(0, this.timeLeft - dt)
    if (this.shrine.hp <= 0) {
      this.breakSeal()
      return
    }
    if (this.timeLeft <= 0) {
      this.phase = 'lost'
      this.blasts = []
      this.tell('late', this.shrine.x, this.shrine.y)
      return
    }
    this.crackSeal()
    this.waveIn -= dt
    if (this.waveIn <= 0) {
      this.waveIn = c.wave
      this.waves++
      const count = Math.round((this.stage.wave + Math.floor(this.waves / 3)) * Math.sqrt(this.hard))
      for (let i = 0; i < count; i++) {
        const side = i % 2 === 0 ? -1 : 1
        this.addEnemy('imp', side * (60 + this.random() * 70), this.sealY + this.random() * 40)
        this.enemies[this.enemies.length - 1].isAwake = true
      }
    }
    this.castIn -= dt
    if (this.castIn <= 0) {
      this.castIn = c.cast
      this.blast(this.x, this.y, c.smash, c.warn, 0)
      if (this.stage.number > 4 && this.waves % 2 === 0) this.blast(clamp(this.x + (this.random() - 0.5) * 170, -120, 120), this.y + (this.random() - 0.5) * 60, c.smash, c.warn + 0.25, 0)
    }
  }

  /// The seal is gone. The swarm bursts through the shrine, and the next path, harder than this one, begins right behind it.
  breakSeal() {
    const c = CONFIG.cycle
    this.broken.push({ number: this.stage.number, stars: this.starCount, spirits: this.count, multiplier: this.multiplier })
    this.tell('won', this.shrine.x, this.sealY, { shrineY: this.shrine.y })
    for (const enemy of this.enemies) enemy.hp = 0
    this.blasts = []
    this.gusts = []
    this.embers = []
    this.fires = []
    this.souls = []
    this.isLinked = false
    this.rush = 0
    this.rushBy = 1
    this.powerIn = CONFIG.power.first
    this.passed = { sealY: this.sealY, shrineY: this.shrine.y }
    this.multiplier = Math.min(c.mostMultiplier, this.multiplier + c.multiplier)
    this.energy = 1
    this.calm = c.burst + c.calm
    this.phase = 'burst'
    this.blocked = 0
    this.hold = 0
    this.burstLeft = c.burst
    this.origin = this.shrine.y + c.beyond
    this.burstSpeed = (this.origin - this.y) / c.burst
    this.depth++
    this.stage = stageOf(this.stage.number + 1)
    this.open()
    this.grow(c.gift, this.x, this.y)
  }

  /// A small swarm strikes harder and a large one weaker for each spirit, so the clock is tight for both.
  /// In the last seconds they strike harder and harder, so a seal that is nearly broken gives way.
  strikeSeal(damage) {
    const c = CONFIG.ritual, share = clamp(Math.sqrt(c.fair / Math.max(1, this.count)), c.leastShare, c.mostShare)
    this.shrine.hp -= damage * share * (1 + (c.lastPush - 1) * clamp(1 - this.timeLeft / c.late, 0, 1))
  }

  /// Why the run ended: the clock at the seal ran out, or no spirit was left.
  get reason() { return this.phase !== 'lost' ? null : this.count > 0 ? 'late' : 'lost' }

  /// Every third of the seal that breaks throws back the shadows, frees sparks and silences the shrine for a moment.
  crackSeal() {
    const c = CONFIG.ritual, share = 1 - this.shrine.hp / this.shrine.maxHp
    if (this.cracks >= c.cracks - 1 || share * c.cracks < this.cracks + 1) return
    this.cracks++
    this.castIn = Math.max(this.castIn, c.pause)
    this.blasts = this.blasts.filter(blast => blast.by > 0)
    for (const enemy of this.enemies) {
      if (enemy.kind === 'imp' && Math.abs(enemy.y - this.sealY) < c.burst) enemy.hp = 0
    }
    this.soulsAt(this.x, this.sealY - 30, c.souls)
    this.tell('crack', 0, this.sealY, { step: this.cracks })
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
    this.timeLeft = Math.max(this.timeLeft, CONFIG.ritual.more)
    // Whatever stood closest is thrown away from the new swarm.
    for (const enemy of this.enemies) if (enemy.kind === 'imp' && this.isWithin(enemy, 120)) enemy.hp = 0
    this.grow(CONFIG.swarm.revive, this.x, this.y)
  }
}

/// A simple player for the tests and the demo. Sources/Core/Pilot.swift plays in the same way.
class Pilot {
  /// `skill` 1 reads the path, 0 walks straight on without gathering.
  constructor(skill = 1) { this.skill = skill }

  /// The form that helps most until the next gate.
  static worth(swarm, form, from, isRisky) {
    const next = swarm.gates.find(gate => gate.y > from)
    const until = next ? next.y : swarm.arena + 1
    let worth = form === swarm.form ? 3 : 0
    if (form === 'air') worth += 4
    if (isRisky) worth += swarm.count >= 45 ? 4 : -20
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
    let goalX = 0, isHeld = false
    const gate = swarm.gates.find(one => one.taken === 0)
    if (this.skill > 0) {
      if (swarm.phase === 'path') {
        if (gate && gate.y - swarm.y < 260) {
          goalX = Pilot.worth(swarm, gate.left, gate.y, gate.risk < 0) >= Pilot.worth(swarm, gate.right, gate.y, gate.risk > 0) ? -70 : 70
        }
        isHeld = swarm.cords.some(cord => !cord.isCut && cord.y - swarm.y > -20 && cord.y - swarm.y < swarm.radius + 130)
        if (!isHeld && swarm.energy > (swarm.isHeld ? 0.35 : 0.8)) {
          const near = swarm.enemies.filter(e => e.isAwake && swarm.isWithin(e, swarm.radius + 45)).length
          const cordsAhead = swarm.cords.some(cord => !cord.isCut && cord.y - swarm.y < 420 && cord.y > swarm.y)
          isHeld = near >= 3 && !cordsAhead
        }
      } else {
        isHeld = swarm.energy > (swarm.isHeld ? 0.05 : 0.8)
      }
      const danger = swarm.blasts.find(b => b.left < 0.8 && swarm.isWithin(b, b.radius + 25))
      if (danger && !(gate && gate.y - swarm.y < 60)) {
        goalX = danger.x > 0 ? danger.x - 95 : danger.x + 95
        isHeld = true
      }
    }
    const most = 5
    return { dx: clamp(goalX - swarm.targetX, -most, most), isHeld }
  }
}

if (typeof module !== 'undefined') module.exports = { CONFIG, UPGRADES, STAGES, FORMS, Swarm, Pilot, stageOf, upgradeCost, essenceFor, clamp }
