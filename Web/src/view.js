// Draws a swarm and its path. Sources/Rendering does the same with SpriteKit.
/// How far the eye is behind the lower edge. At this distance ahead everything is half as large.
const EYE = 560
/// The bridge ends below the shrine. All lines meet this many units higher, in the shrine itself.
const SHRINE = 60, HORIZON = 0.205
/// The railing stands here, outside the lane.
const RAIL = 164

class Camera {
  constructor() { this.y = -150; this.side = 0; this.shake = 0 }
  fit(width, height, top, bottom) {
    this.width = width
    this.height = height
    this.unit = Math.min(width / 326, height / 610)
    this.base = height - bottom - 34 * this.unit
    this.horizon = height * HORIZON
    /// From the lower edge up to the point where all lines meet.
    this.rise = (this.base - this.horizon) / this.unit + SHRINE
    /// The bridge is drawn up to here. It is this small there.
    this.least = SHRINE / this.rise
    this.end = EYE / this.least - EYE
  }
  aim(swarm, dt, isNew) {
    const goal = swarm.phase === 'path' ? swarm.y - 128 : Math.min(swarm.y - 128, swarm.sealY - 208), pull = isNew ? 1 : Math.min(1, dt * 5)
    this.y += (goal - this.y) * pull
    // The eye leans a little to the side of the swarm, so near things slide past far ones.
    this.side += (swarm.x * 0.1 - this.side) * pull
    this.shake = Math.max(0, this.shake - dt * 5)
  }
  /// The one curve of depth, for the floor, the railing, shadows and everything that stands on the bridge:
  /// twice as far from the eye is half as large, and half as far below the point where all lines meet.
  see(x, y) {
    const scale = EYE / (EYE + Math.max(-240, y - this.y))
    return { x: this.width / 2 + (x - this.side) * scale * this.unit, y: this.base - this.rise * (1 - scale) * this.unit, scale: scale * this.unit }
  }
  /// How much a circle on the floor is squashed at this place.
  tilt(y) { return this.rise / (EYE + Math.max(-240, y - this.y)) }
  /// The bridge itself stays clear almost to its end.
  clearFloor(y) { return clamp((EYE / (EYE + y - this.y) / this.least - 1) * 2, 0, 1) }
  /// Far things fade into the mist.
  clear(y) { return clamp(1.7 - (y - this.y) / 900, 0, 1) }
}

const pictures = {}
function picture(name, density) {
  const key = name + '@' + density
  return pictures[key] ??= paint(name, density)
}
/// A picture that came in later is drawn again.
function forget(name) { for (const key of Object.keys(pictures)) if (key.startsWith(name + '@') || key.startsWith('white-' + name + '@')) delete pictures[key] }
const tinted = {}
function tint(name, color, density) {
  const key = name + color
  if (tinted[key]) return tinted[key]
  const from = paint(name, density), g = from.getContext('2d')
  g.setTransform(1, 0, 0, 1, 0, 0)
  g.globalCompositeOperation = 'source-in'
  g.fillStyle = color
  g.fillRect(0, 0, from.width, from.height)
  return tinted[key] = from
}
/// A number from 0 to 1 that always belongs to the same place in the forest.
function placeNumber(index, salt) {
  const value = Math.imul(index * 73 + salt * 151 + 7, 2654435761 | 0) >>> 0
  return ((value ^ (value >>> 15)) >>> 0) % 1000 / 1000
}


/// How long one picture of the stones is on the path. The largest copy comes first.
const STONES = 384, stones = []
const stoneImage = new Image()
stoneImage.onload = () => {
  for (const size of [1024, 512, 256, 128]) {
    const copy = document.createElement('canvas')
    copy.width = copy.height = size
    const g = copy.getContext('2d')
    g.imageSmoothingQuality = 'high'
    g.drawImage(stoneImage, 0, 0, size, size)
    const edge = picture('bridgeedge', 3)
    g.drawImage(edge, 0, 0, edge.width, edge.height, 0, 0, size, size)
    stones.push(copy)
  }
}
stoneImage.src = BRIDGE

/// The painting is 941 wide. Its road starts at this height, where the bridge of the game ends.
const PAINTED_HORIZON = 475
/// Where Tools/cut-backdrop.py took each layer from the painting, from back to front, how large it is shown and how far it slides.
/// The shrine and its torii are a little smaller than painted, so both fit between the top of the screen and the bridge.
const layers = [
  ['backdrop-sky', 0, 0, 1, 0.01, 0], ['backdrop-woods', 0, 146, 1, 0.03, 1], ['backdrop-torii', 322, 98, 0.74, 0.04, 2],
  ['backdrop-shrine', 180, 180, 0.74, 0.06, 3], ['backdrop-sakura-left', 0, 340, 1, 0.1, 5], ['backdrop-sakura-right', 706, 336, 1, 0.1, 5]
].map(([name, x, y, share, move, sway]) => {
  const image = new Image()
  image.src = BACKDROP[name] ?? ''
  return { image, x, y, share, move, sway }
})

/// Wooden bridges that lead from both sides to the lane, cut out by Tools/cut-side-bridges.py: far railing, deck, near railing.
/// One pair comes every `gap` units and is `deep` units long on the path. They are drawn before the lane, which covers their inner ends.
const SIDE = { gap: 1100, first: 620, deep: 230, end: 162, far: 1400, clear: 0.9 }
const sideBridge = ['back', 'deck', 'front'].map(name => {
  const image = new Image()
  image.src = BACKDROP['side-bridge-' + name] ?? ''
  return image
})

/// How large each gate is shown, and where its seal hangs.
const GATE = {
  air: { picture: 'gate-air', up: 44, wide: 56 }, fire: { picture: 'gate-fire', up: 51, wide: 56 },
  earth: { picture: 'gate-earth', up: 44, wide: 56 }, lightning: { picture: 'gate-lightning-painted', up: 50, wide: 60 }
}
for (const name of Object.keys(PAINTED)) PAINTED[name].onload = () => forget(name)

class View {
  constructor(canvas) {
    this.canvas = canvas
    this.g = canvas.getContext('2d')
    this.camera = new Camera()
    this.flashes = []
    this.words = []
    this.skin = 'wisp'
    this.aura = 'mist'
    this.time = 0
    this.hits = new Map()
    this.linkGlow = 0
    this.seen = new Map()
    this.blows = 0
    this.sums = { won: 0, lost: 0, wait: 0 }
    this.isCalm = matchMedia('(prefers-reduced-motion: reduce)').matches
  }

  fit(width, height, density, top, bottom) {
    this.density = density
    this.canvas.width = Math.round(width * density)
    this.canvas.height = Math.round(height * density)
    this.camera.fit(width, height, top, bottom)
    const g = this.g, horizon = this.camera.horizon, unit = this.camera.unit
    const mist = g.createLinearGradient(0, horizon - 60 * unit, 0, horizon + 110 * unit)
    for (const [stop, color] of [[0, '#a06cc000'], [0.36, '#a06cc070'], [0.55, '#8a66b880'], [1, '#6858ad00']]) mist.addColorStop(stop, color)
    this.mist = mist
    const shade = g.createLinearGradient(0, 0, 0, horizon)
    shade.addColorStop(0, '#120f2e99'); shade.addColorStop(1, '#120f2e00')
    this.shade = shade
    const edge = g.createRadialGradient(width / 2, height * 0.52, height * 0.3, width / 2, height * 0.52, height * 0.66)
    edge.addColorStop(0, '#0b082000'); edge.addColorStop(1, '#0b0820b8')
    this.edge = edge
  }

  reset() { this.flashes = []; this.words = []; this.seen.clear(); this.sums = { won: 0, lost: 0, wait: 0 }; this.linkGlow = this.readyGlow = 0; this.stop = 0; this.bump = null; this.speed = 0; this.isNew = true }

  /// Turns what happened in the rules into short effects. They never change the rules.
  note(events, swarm) {
    // Before anything new is shown, what belongs to the last gate, phase or cycle goes.
    if (events.some(event => event.kind === 'won')) this.clear(true)
    else if (events.some(event => ['shift', 'ritual', 'lost', 'late'].includes(event.kind))) this.clear(false)
    const color = TINT[swarm.form || 'none']
    for (const event of events) {
      const { kind, x, y } = event
      // At the seal the whole swarm strikes, so only every third blow is shown: the spirits have to stay visible.
      if (kind === 'hit' && this.flashes.length < 60 && (event.on !== 'seal' || this.blows++ % 3 === 0)) {
        // A single spirit strikes in the manner of its form: with a cut, a lick of flame, a flying stone or a spark.
        const [fromX, fromY] = event.from
        if (swarm.form === 'fire') this.flash('flame', x + (fromX - x) * 0.3, y, 0.34, { size: 0.9 })
        else if (swarm.form === 'earth') {
          this.flash('pop', x, y, 0.26, { color: '#c79f61', size: 40 })
          this.flash('shard', fromX, fromY, 0.24, { toX: x, toY: y, color: '#c79f61', size: 11, lift: 14, turn: 14 })
        } else if (swarm.form === 'lightning') this.flash('bolt', fromX, fromY, 0.13, { toX: x, toY: y, wide: 20 })
        else if (swarm.form === 'air') this.flash('dart', fromX, fromY, 0.16, { toX: x, toY: y })
        else this.flash('slash', fromX, fromY, 0.14, { toX: x, toY: y, color })
        if (event.on === 'seal' && swarm.form === 'earth') this.art('crystal', x, y, 0.3, { size: 0.45, up: 12 })
        else if (event.on === 'seal') this.flash('pop', x, y, 0.16, { color: '#ffffff', size: 26 })
      }
      if (kind === 'bolt') {
        // The great bolt, twice for a white core, and a web of sparks at every foe.
        for (const [seconds, wide] of [[0.32, 84], [0.24, 50]]) this.flash('bolt', event.from[0], event.from[1], seconds, { toX: x, toY: y, wide })
        this.art('web', x, y, 0.3, { size: 0.62, up: 26 })
        this.scatter(x, y, 3, '#e2d2ff')
      }
      if (kind === 'gust') this.flash('ring', x, y, 0.25, { color: TINT.air, size: 120 })
      if (kind === 'slice') { this.flash('slash', x - 26, y - 8, 0.2, { toX: x + 26, toY: y + 8, color: PALE.air, wide: 12 }); this.art('swirl', x, y, 0.3, { size: 0.7, up: 22, spin: 1.4, isLight: true }) }
      if (kind === 'toss') this.flash('pop', x, y, 0.2, { color: TINT.fire, size: 60 })
      if (kind === 'burst') {
        this.jolt(0.5)
        this.flash('pop', x, y, 0.36, { color: '#ff8a3d', size: event.radius * 2.7 })
        this.art('crescent', x, y, 0.4, { size: event.radius / 46, turn: -2.4, spin: 2.6 })
        this.scatter(x, y, 10, '#ffb060')
      }
      if (kind === 'pulse') {
        this.jolt(0.8)
        this.flash('ward', x, y, 0.5, { size: event.radius * 2.1 })
        this.art('dome', x, y, 0.65, { size: event.radius / 62, up: 24, isLight: true, isBound: true })
        // Crystals break out of the bridge where the ring ends.
        for (let i = 0; i < 9; i++) { const turn = i / 9 * Math.PI * 2 + 0.3; this.flash('slab', x + Math.cos(turn) * event.radius * 0.82, y + Math.sin(turn) * event.radius * 0.82, 0.55, { name: 'crystal', size: 0.6 + placeNumber(i, 71) * 0.3 }) }
      }
      if (kind === 'kill') {
        this.flash('pop', x, y, 0.35, { color: LIME, size: event.enemy === 'brute' ? 130 : 44 })
        this.scatter(x, y, event.enemy === 'brute' ? 12 : 3, '#fff3b8')
        if (event.enemy === 'brute') { this.hold(0.07); this.jolt(1); this.flash('ring', x, y, 0.4, { color: LIME, size: 230 }) }
      }
      if (kind === 'fade') { this.sums.lost++; this.flash('pop', x, y, 0.4, { color: '#ffffff', size: 26 }) }
      if (kind === 'block') this.art('orbit', x, y, 0.3, { size: 0.36, up: 14, spin: 1, isLight: true })
      if (kind === 'blast') { this.flash('pop', x, y, 0.4, { color: LIME, size: event.radius * 2.6 }); this.scatter(x, y, 7, LIME); this.jolt(1) }
      if (kind === 'shift') { this.enter(event.form, x, y, swarm); this.flash('ring', x, y, 0.6, { color: TINT[event.form], size: 300 }); this.scatter(x, y, 16, TINT[event.form]); if (event.added) this.say(`+${event.added}`, x, y + 30, TINT[event.form], 34) }
      if (kind === 'cut') { this.flash('slash', -150, y, 0.3, { toX: 150, toY: y, color: PALE[swarm.form || 'none'], wide: 16 }); this.scatter(x, y, 9, color); this.jolt(0.45) }
      if (kind === 'tear') this.jolt(0.45)
      if (kind === 'wall') {
        this.hold(0.08)
        this.jolt(1.2)
        for (let i = -2; i <= 2; i++) { this.flash('pop', i * 60, y, 0.5, { color: TINT.fire, size: 90 }); this.scatter(i * 60, y, 4, '#ffb27a') }
        this.shatter(y, 8, '#c98a5a')
      }
      if (kind === 'born') { this.sums.won++; this.flash('pop', x, y, 0.3, { color, size: 34 }) }
      if (kind === 'soul') this.flash('pop', x, y, 0.22, { color: '#fff3b8', size: 40 })
      if (kind === 'clash') {
        // First contact: the swarm braces itself and strikes.
        this.bump = { kind, age: 0 }
        this.hold(0.05)
        this.jolt(0.7)
        this.flash('ring', x, y, 0.35, { color: '#ffffff', size: 260 })
      }
      if (kind === 'crack') {
        this.bump = { kind, age: 0 }
        this.hold(0.08)
        this.jolt(1.3)
        this.shatter(y, 10)
        this.art('sealburst', 0, y, 0.5, { size: 0.55, up: 88, isLight: true })
        this.flash('ring', x, y, 0.6, { color: '#ffffff', size: 420 })
      }
      if (kind === 'late') { this.jolt(1.6); for (const size of [360, 620]) this.flash('ring', swarm.x, swarm.y, 0.8, { color: '#ff5470', size }) }
      if (kind === 'won') {
        this.bump = { kind, age: 0 }
        this.hold(0.16)
        this.jolt(2.4)
        // Gold bursts out of the freed shrine and rains over the swarm.
        this.flash('pop', 0, y, 0.9, { color: '#ffd27a', size: 620 })
        this.art('sealburst', 0, y, 1.2, { size: 1.5, up: 96 })
        for (let i = 0; i < 30; i++) {
          const turn = placeNumber(i, 91), far = placeNumber(i, 92)
          this.flash('mote', (turn - 0.5) * 60, y + 20, 0.7 + far * 0.6, { toX: (turn - 0.5) * 420, toY: y + 60 - far * 330, color: i % 3 ? '#ffd27a' : '#ffffff', size: 24, age: -(i % 5) * 0.04 })
        }
        this.say('×' + swarm.multiplier, 0, y + 50, '#ffd27a', 64)
        this.shatter(y, 26)
        for (const at of [y, event.shrineY]) { this.scatter(x, at, 18, '#ffffff'); this.flash('ring', x, at, 1.1, { color: PALE[swarm.form || 'none'], size: 560 }) }
      }
    }
  }
  /// The swarm goes through a gate: a blink of stillness, a small shake, and what each form does to the bridge ahead.
  enter(form, x, y, swarm) {
    const radius = swarm.radius
    this.bump = { kind: form, age: 0 }
    this.lastHold = -1
    this.hold(0.07)
    this.jolt({ air: 0.6, fire: 0.9, earth: 1.5, lightning: 0.9 }[form])
    const front = y + radius
    if (form === 'air') for (let i = 0; i < 3; i++) this.flash('sweep', x, front, 0.5, { toX: x * 0.6, toY: front + 370, size: 190 + i * 30, age: -i * 0.07 })
    if (form === 'air') {
      // Two whirlwinds clear the sides, and the wind closes around the swarm.
      for (const side of [-1, 1]) this.art('vortex', x + side * 34, front, 0.75, { toX: side * 112, toY: front + 330, size: 1.15, up: 40 })
      this.art('swirl', x, y, 0.42, { size: radius / 38, up: 14, spin: 2.2, isLight: true, isBound: true })
    }
    if (form === 'fire') {
      this.flash('pop', x, y, 0.4, { color: '#ff8a3d', size: 330 })
      for (const turn of [0, Math.PI]) this.art('crescent', x, y, 0.55, { size: radius / 36, up: 14, turn, spin: 3, isBound: true })
      for (let i = 0; i < 12; i++) { const turn = i / 12 * Math.PI * 2; this.flash('flame', x + Math.cos(turn) * (radius + 24), y + Math.sin(turn) * (radius + 24), 0.5, { size: 1.7 }) }
    }
    if (form === 'earth') {
      this.flash('ward', x, y, 0.6, { size: radius * 4.4 })
      this.art('orbit', x, y, 0.6, { size: radius / 40, up: 18, spin: 1.2, isLight: true, isBound: true })
      // The ground breaks open in a wedge that runs ahead.
      for (let i = 0; i < 7; i++) for (const side of [-1, 1]) this.flash('slab', x * (1 - i / 9) + side * (14 + i * 13), front + 16 + i * 44, 0.5, { size: 1.15 - i * 0.06, age: -i * 0.045 })
    }
    if (form === 'lightning') {
      this.flash('pop', x, y, 0.22, { color: TINT.lightning, size: 300 })
      this.art('web', x, y, 0.45, { size: radius / 32, up: 10, isBound: true })
      for (const side of [-1, 1]) {
        let fromX = x, fromY = y
        for (let i = 1; i < 5; i++) {
          const toX = x * (1 - i / 6) + side * (i % 2 ? 78 : 26), toY = front + i * 70 - 30
          this.flash('bolt', fromX, fromY, 0.28, { toX, toY, wide: 62, age: -i * 0.025 })
          fromX = toX; fromY = toY
        }
        // It runs on along the railing.
        for (let i = 0; i < 6; i++) this.flash('bolt', side * RAIL, y + i * 62, 0.24, { toX: side * (RAIL - 3 + i % 2 * 6), toY: y + (i + 1) * 62, wide: 52, age: -i * 0.05 })
      }
      // The barricade ahead crackles from the middle to both ends, three times.
      const wall = swarm.walls.find(one => one.hp > 0 && one.y > y && one.y - y < CONFIG.answer.reach)
      if (wall) for (let i = 0; i < 9; i++) {
        const side = i % 3 - 1
        this.art('grid', side * 104, wall.y, 0.24, { size: 1.15, up: 44, isLight: true, age: -0.06 - Math.floor(i / 3) * 0.16 - Math.abs(side) * 0.06 })
      }
    }
  }
  /// Squash and stretch of one spirit after a gate or a break in the seal. The wave runs from the front of the swarm to its end.
  shapeOf(spirit, swarm) {
    const still = { wide: 1, high: 1, lift: 0, x: 0 }
    if (!this.bump) return still
    const { kind, age } = this.bump, t = age - Math.max(0, swarm.y + swarm.radius - spirit.y) * 0.0009
    if (t < 0 || t > 0.9) return still
    const spring = Math.exp(-6 * t) * Math.cos(19 * t) * (this.isCalm ? 0.25 : 1), hop = long => t < long ? Math.sin(t / long * Math.PI) * (this.isCalm ? 0.25 : 1) : 0
    if (kind === 'air') return { wide: 1 - 0.34 * spring, high: 1 + 0.6 * spring, lift: 26 * hop(0.45), x: 0 }
    if (kind === 'fire') return { wide: 1 + 0.5 * spring, high: 1 + 0.5 * spring, lift: 10 * hop(0.25), x: 0 }
    if (kind === 'earth') {
      // Up, and down again as a flat stone.
      if (t < 0.13) return { wide: 0.9, high: 1.15, lift: 30 * hop(0.13), x: 0 }
      const land = Math.exp(-7 * (t - 0.13)) * Math.cos(17 * (t - 0.13)) * (this.isCalm ? 0.25 : 1)
      return { wide: 1 + 0.5 * land, high: 1 - 0.48 * land, lift: 0, x: 0 }
    }
    if (kind === 'lightning') {
      const side = (Math.floor(t * 28) + spirit.id) % 2 ? 1 : -1, left = Math.max(0, 1 - t / 0.42) * (this.isCalm ? 0.25 : 1)
      return { wide: 1 + side * 0.32 * left, high: 1 - side * 0.32 * left, lift: 8 * left, x: side * 9 * left }
    }
    return kind === 'won' ? { wide: 1 - 0.3 * spring, high: 1 + 0.55 * spring, lift: 0, x: 0 } : { wide: 1 + 0.36 * spring, high: 1 - 0.34 * spring, lift: 0, x: 0 }
  }
  /// A blink in which the game stands still. The loop waits for it.
  hold(seconds) { if (this.time - (this.lastHold ?? -1) > 0.3) { this.stop = seconds; this.lastHold = this.time } }
  jolt(strength) { if (!this.isCalm) this.camera.shake = Math.max(this.camera.shake, strength) }
  scatter(x, y, count, color) {
    for (let i = 0; i < count; i++) {
      const turn = i * 2.4 + x, far = 26 + (i * 17 + y) % 30
      this.flash('mote', x, y, 0.35 + (i % 4) * 0.07, { toX: x + Math.cos(turn) * far, toY: y + Math.sin(turn) * far * 0.7, color, size: 11 })
    }
  }
  /// Pieces that fly up and fall down again, along the whole width. Without a color they are glass of the seal.
  shatter(y, count, color) {
    for (let i = 0; i < count; i++) {
      const x = (i / (count - 1) - 0.5) * 250, turn = placeNumber(i, 61)
      this.flash('shard', x, y, 0.6 + turn * 0.5, { toX: x * 1.35 + (turn - 0.5) * 70, toY: y - 40 + placeNumber(i, 62) * 150, color, size: 16 + placeNumber(i, 63) * 22, lift: 60 + turn * 110, turn: (turn - 0.5) * 14 })
    }
  }
  /// A painted effect that faces the eye. It can fly to a place, and it turns by `spin` on its way. What is bound stays with the swarm.
  art(name, x, y, seconds, extra) { this.flash('art', x, y, seconds, { name, toX: x, toY: y, size: 1, up: 0, turn: 0, spin: 0, isLight: false, ...extra }) }
  flash(kind, x, y, seconds, extra) { if (this.flashes.length < 130) this.flashes.push({ kind, x, y, age: 0, seconds, ...extra }) }
  /// Large words, like the gift of a gate, take the place of all others.
  say(text, x, y, color, size) { this.words = [{ text, x, y, color, size, age: 0 }] }
  /// A small number appears only where it can be read: not over another one, and at most three at a time. Returns whether it did.
  murmur(text, x, y, color) {
    const at = this.camera.see(x, y), unit = this.camera.unit
    const isFree = this.words.length < 3 && this.words.every(word => {
      const other = this.camera.see(word.x, word.y), size = word.size / 22
      return Math.abs(other.x - at.x) > 44 * unit * size || Math.abs(other.y - (30 + word.age * 50) * other.scale - at.y + 30 * at.scale) > 24 * unit * size
    })
    if (isFree) this.words.push({ text, x, y, color, size: 22, age: 0 })
    return isFree
  }
  /// Nothing of an earlier moment stays: at a broken seal everything goes, otherwise only what still waits for its turn.
  clear(isAll) {
    this.flashes = isAll ? [] : this.flashes.filter(flash => flash.age >= 0)
    this.words = []
    this.sums = { won: 0, lost: 0, wait: 0.4 }
    if (!isAll) return
    this.seen.clear()
    this.linkGlow = this.readyGlow = 0
  }

  /// Compares strength with the last frame: what was hit lights up, and its losses are added up to one number.
  watch(swarm, dt) {
    // A gate that is close or the seal, which has its own bar, matters more than the damage of single blows.
    const isQuiet = swarm.phase !== 'path' || swarm.gates.some(gate => gate.taken === 0 && gate.y > swarm.y && gate.y - swarm.y < 200)
    const now = new Map(), look = (key, thing, x, y, isBig) => {
      const mark = this.seen.get(key) ?? { hp: thing.hp, sum: 0, wait: 0, glow: 0, rest: 0 }
      if (thing.hp < mark.hp) { mark.sum += mark.hp - thing.hp; if (mark.rest <= 0) { mark.glow = 1; mark.rest = 0.2 } }
      mark.hp = thing.hp
      mark.wait -= dt
      mark.rest -= dt
      mark.glow = Math.max(0, mark.glow - dt * 9)
      if (isQuiet) mark.sum = 0
      if (isBig && mark.wait <= 0 && mark.sum >= 5 && this.murmur(String(Math.round(mark.sum)), x, y, '#fff3d6')) {
        mark.sum = 0
        mark.wait = 0.7
      }
      now.set(key, mark)
    }
    for (const enemy of swarm.enemies) look(enemy.id, enemy, enemy.x, enemy.y + 40, enemy.kind !== 'imp')
    for (const wall of swarm.walls) if (wall.hp > 0) look('wall' + wall.y, wall, swarm.x, wall.y + 30, true)
    if (swarm.phase === 'ritual') look('seal', swarm.shrine, swarm.x, swarm.sealY + 10, true)
    this.seen = now
    const sums = this.sums
    sums.wait -= dt
    if (sums.wait > 0 || sums.won + sums.lost === 0) return
    // Won and lost spirits are one number beside the swarm: what changed in the end.
    const change = sums.won - sums.lost, side = swarm.x > 0 ? -1 : 1
    const isSaid = change === 0 || this.murmur((change > 0 ? '+' : '−') + Math.abs(change), swarm.x + side * (swarm.radius + 22), swarm.y - 10, change > 0 ? PALE[swarm.form || 'none'] : '#ff8f8f')
    if (isSaid) this.sums = { won: 0, lost: 0, wait: 0.7 }
  }
  glowOf(key) { return this.seen.get(key)?.glow ?? 0 }

  draw(swarm, dt) {
    const g = this.g, camera = this.camera
    this.time += dt
    if (this.bump) this.bump.age += dt
    const before = camera.y
    camera.aim(swarm, dt, this.isNew)
    if (!this.isNew && dt > 0) this.speed += ((camera.y - before) / dt - this.speed) * Math.min(1, dt * 6)
    this.isNew = false
    g.setTransform(this.density, 0, 0, this.density, 0, 0)
    g.globalAlpha = 1
    this.watch(swarm, dt)
    this.drawBackdrop(swarm)
    if (camera.shake > 0) g.translate(Math.sin(this.time * 71) * camera.shake * 3, Math.cos(this.time * 83) * camera.shake * 2.2)
    this.drawPath()
    g.globalAlpha = 1
    g.fillStyle = this.mist
    g.fillRect(-9, 0, camera.width + 18, camera.height)
    this.drawStreaks()
    this.drawFlat(swarm)
    this.drawStanding(swarm)
    this.drawEffects(swarm, dt)
    g.setTransform(this.density, 0, 0, this.density, 0, 0)
    this.drawAir()
    g.globalAlpha = 1
    g.fillStyle = this.edge
    g.fillRect(0, 0, camera.width, camera.height)
    g.fillStyle = this.shade
    g.fillRect(0, 0, camera.width, camera.horizon)
    this.drawWords(dt)
  }

  /// The layers of the painted shrine and drifting mist. The nearer a layer is, the more it moves.
  drawBackdrop(swarm) {
    const g = this.g, camera = this.camera, unit = camera.unit, horizon = camera.horizon
    // Wider than the screen, so the sides of the painting stay out of sight while the layers move.
    const size = Math.max(1.14 * camera.width / 941, (horizon + 12 * unit) / PAINTED_HORIZON)
    this.slide = (this.slide ?? 0) + (swarm.x - (this.slide ?? 0)) * 0.08
    g.fillStyle = '#6858ad'
    g.fillRect(0, 0, camera.width, camera.height)
    for (const { image, x, y, share, move, sway } of layers) {
      const full = size * share
      const shift = (this.slide * move + Math.sin(camera.y * 0.0012) * sway) * unit
      if (image.width) g.drawImage(image, camera.width / 2 + (x - 470.5) * full - shift, horizon + 12 * unit + (y - PAINTED_HORIZON) * full, image.width * full, image.height * full)
    }
    this.drawSideBridges()
    for (let i = 0; i < 9; i++) {
      const depth = 0.4 + placeNumber(i, 5) * 0.6, loop = (camera.y * 0.0011 * depth + placeNumber(i, 6)) % 1, side = i % 2 ? 1 : -1
      const size = (150 + 190 * loop) * unit * depth
      g.globalAlpha = 0.6 * Math.sin(loop * Math.PI)
      g.drawImage(tint('cloud', '#a99ad2', 1), camera.width * (0.5 + side * (0.2 + loop * 0.42)) + Math.sin(this.time * 0.13 + i) * 9 - size / 2, horizon + (camera.height - horizon) * loop * 0.8, size, size * 0.27)
    }
    g.globalAlpha = 1
  }

  /// The side bridges glide past with the lane: both ends of the deck follow the same curve of depth.
  drawSideBridges() {
    const g = this.g, camera = this.camera, [back, deck, front] = sideBridge
    const nearest = Math.ceil((camera.y - 60 - SIDE.first) / SIDE.gap)
    for (const index of [nearest + 1, nearest]) {
      const y = SIDE.first + index * SIDE.gap, ahead = y - camera.y
      if (ahead > SIDE.far) continue
      g.globalAlpha = clamp((SIDE.far - ahead) / 450, 0, 1) * SIDE.clear
      for (const side of [-1, 1]) {
        const near = camera.see(side * SIDE.end, y), far = camera.see(side * SIDE.end, y + SIDE.deep), middle = (near.scale + far.scale) / 2
        g.save()
        // The pictures show the left side.
        g.scale(-side, 1)
        const put = (image, inner, foot, wide, high) => { if (image.width) g.drawImage(image, -side * inner - wide, foot - high, wide, high) }
        put(back, far.x, far.y, 387 * far.scale, 55 * far.scale)
        put(deck, far.x - side * (SIDE.end - 120) * middle, near.y, 480 * middle, near.y - far.y)
        // Its posts reach far below the lane.
        put(front, near.x, near.y + 139 * near.scale, 384 * near.scale, 195 * near.scale)
        g.restore()
      }
    }
    g.globalAlpha = 1
  }

  /// Wind along both railings. It shows only at high speed and runs faster than the floor, so a fight is calm and the way to it is not.
  drawStreaks() {
    const rush = clamp((this.speed - 120) / 90, 0, 1), camera = this.camera
    if (this.isCalm || rush === 0) return
    const image = tint('tether', '#ffffff', 2)
    for (let i = 0; i < 16; i++) {
      const loop = (camera.y * 0.0022 + placeNumber(i, 101)) % 1, far = 760 * (1 - ((loop + 1) % 1)) - 150, side = i % 2 ? 1 : -1
      const x = side * (RAIL - 12 + placeNumber(i, 102) * 46), up = 4 + placeNumber(i, 103) * 58
      const [from, to] = [far, far + 110 + placeNumber(i, 104) * 90].map(ahead => { const at = camera.see(x, camera.y + ahead); return { x: at.x, y: at.y - up * at.scale, scale: at.scale } })
      this.between(image, from, to, 11 * from.scale, rush * 0.8 * Math.sin(((loop + 1) % 1) * Math.PI))
    }
  }

  /// Petals fall in front of everything, and embers rise between them.
  drawAir() {
    const g = this.g, { width, height, unit } = this.camera, time = this.time, petal = picture('petal', 3)
    for (let i = 0; i < 20; i++) {
      const pace = 0.05 + placeNumber(i, 11) * 0.05, fall = (time * pace + placeNumber(i, 12)) % 1, size = (6 + placeNumber(i, 13) * 7) * unit
      const x = ((placeNumber(i, 14) + time * 0.018 + Math.sin(time * 0.8 + i) * 0.03 - this.camera.y * 0.0002) % 1 + 1) % 1 * (width + 40) - 20
      g.globalAlpha = 0.85 * Math.min(1, (1 - fall) * 4)
      g.save()
      g.translate(x, fall * (height + 30) - 15)
      g.rotate(time * (0.6 + pace * 8) + i)
      g.scale(1, 0.55 + 0.45 * Math.sin(time * 2.1 + i))
      g.drawImage(petal, -size / 2, -size * 0.38, size, size * 0.75)
      g.restore()
    }
    g.globalCompositeOperation = 'lighter'
    const ember = tint('spark', '#ffb060', 3)
    for (let i = 0; i < 14; i++) {
      const rise = (time * (0.05 + placeNumber(i, 21) * 0.06) + placeNumber(i, 22)) % 1, edge = placeNumber(i, 23) * 0.3, size = (6 + placeNumber(i, 24) * 6) * unit
      g.globalAlpha = Math.sin(rise * Math.PI) * (0.6 + 0.4 * Math.sin(time * 7 + i))
      g.drawImage(ember, width * (i % 2 ? edge : 1 - edge) + Math.sin(time + i) * 12, height * (0.95 - rise * 0.75), size, size)
    }
    g.globalCompositeOperation = 'source-over'
  }

  /// A picture that lies flat on the ground: its height shrinks with the view.
  flat(image, x, y, width, height, alpha = 1, turn = 0) {
    const at = this.camera.see(x, y), g = this.g
    g.globalAlpha = alpha
    g.save()
    g.translate(at.x, at.y)
    g.scale(at.scale, at.scale * this.camera.tilt(y))
    if (turn) g.rotate(turn)
    g.drawImage(image, -width / 2, -height / 2, width, height)
    g.restore()
  }

  stand(name, x, y, size = 1, alpha = 1, lift = 0, flip = 1, density = this.density * 1.3, stretch = 1, clear = this.camera.clear(y)) {
    const at = this.camera.see(x, y), [full, height, foot] = ART[name], width = full * stretch, scale = at.scale * size
    if (at.y - height * scale > this.camera.height || at.y < -60) return
    this.g.globalAlpha = alpha * clear
    const image = picture(name, density)
    if (flip < 0) {
      this.g.save()
      this.g.translate(at.x, 0)
      this.g.scale(-1, 1)
      this.g.drawImage(image, -width * scale / 2, at.y - height * scale * foot - lift * scale, width * scale, height * scale)
      this.g.restore()
    } else this.g.drawImage(image, at.x - width * scale / 2, at.y - height * scale * foot - lift * scale, width * scale, height * scale)
  }

  /// The strips of the floor from the lower edge to the horizon. The farther away, the longer a strip is on the path,
  /// so all of them are a few points high on the screen.
  strips() {
    const camera = this.camera, list = []
    for (let y = Math.floor((camera.y - 96) / 8) * 8, step = 8; y < camera.y + camera.end; y += step) {
      const scale = EYE / (EYE + y - camera.y), best = scale > 0.7 ? 8 : scale > 0.45 ? 16 : scale > 0.3 ? 32 : scale > 0.2 ? 64 : 128
      // A longer strip starts only where the picture of the stones can be cut that way.
      while (step < best && y % (step * 2) === 0) step *= 2
      list.push([y, step])
    }
    return list
  }

  /// The stones of bridge.png. Smaller copies are used far away, so the stones do not flicker.
  drawPath() {
    const camera = this.camera
    for (const [y, step] of this.strips().reverse()) {
      const low = camera.see(0, y), high = camera.see(0, y + step), scale = (low.scale + high.scale) / 2, place = ((y % STONES) + STONES) % STONES
      const image = stones.find(one => one.width < 680 * scale * this.density) ?? stones.at(-1)
      this.g.globalAlpha = camera.clearFloor(y)
      if (image) this.g.drawImage(image, 0, (STONES - place - step) * image.height / STONES, image.width, step * image.height / STONES, low.x - 170 * scale, high.y, 340 * scale, low.y - high.y + 0.7)
    }
  }

  /// A piece of the railing between two places on the path. Its upright lines stay upright, and its beams run to the vanishing point.
  panel(name, x, y, next, alpha) {
    const g = this.g, from = this.camera.see(x, y), to = this.camera.see(x, next), [width, height] = ART[name], scale = (from.scale + to.scale) / 2
    g.globalAlpha = alpha
    g.save()
    g.transform((to.x - from.x) / width, (to.y - from.y) / width, 0, scale, from.x, from.y - height * scale)
    g.drawImage(picture(name, 3), 0, 0, width, height)
    g.restore()
  }

  /// Posts, railing and paper lanterns along both sides. Far away only every third post is left, the one with the lantern.
  addRailing(add, swarm) {
    const camera = this.camera, gap = 72, passed = swarm.passed
    const isNearShrine = y => (y > swarm.arena - 260 && y < swarm.shrine.y + 200) || (passed !== null && y > passed.sealY - 460 && y < passed.shrineY + 200)
    for (let i = Math.floor((camera.y - 140) / gap); i * gap < camera.y + camera.end; i++) {
      const y = i * gap, far = y - camera.y, isMain = i % 3 === 0, isFar = far > 1500
      if (isFar && !isMain) continue
      const alpha = camera.clearFloor(y), next = y + (isFar || (isMain && far + 2 * gap > 1500) ? gap * 3 : gap)
      // Close to a shrine the railing is of stone. Elsewhere a piece is broken now and then.
      const isStone = isNearShrine(y), kind = isStone ? 'panel-stone' : !isFar && placeNumber(i, 111) > 0.86 ? 'panel-broken' : 'panel'
      for (const side of [-1, 1]) add(y, () => {
        // The board covers the edge of the floor.
        const from = camera.see(side * (RAIL + 2), y), to = camera.see(side * (RAIL + 2), next)
        this.between(picture(isStone ? 'beam-stone' : 'beam', 3), from, to, 20 * (from.scale + to.scale) / 2, alpha)
        this.panel(kind, side * (RAIL + 6), y, next, alpha)
        const post = isStone ? 'post-stone' : isMain ? 'lantern' : 'post'
        if (!isStone || isMain) this.stand(post, side * (RAIL + 4) - (post === 'lantern' ? side * 5 : 0), y, 0.9, isMain ? 1 : clamp((1500 - far) / 400, 0, 1), 0, -side, undefined, 1, alpha)
        if (!isMain) return
        this.g.globalCompositeOperation = 'lighter'
        this.flat(tint('glow', '#ff9d4d', 1), side * 128, y - 8, 150, 150, (0.3 + 0.05 * Math.sin(this.time * 5 + i * 2)) * alpha)
        this.g.globalCompositeOperation = 'source-over'
      }, true)
    }
  }

  drawFlat(swarm) {
    const time = this.time, shadow = picture('shadow', 2)
    // What stands on the bridge throws a shadow towards the eye.
    for (const wall of swarm.walls) if (wall.hp > 0 && this.isNear(wall.y)) this.flat(shadow, 0, wall.y - 12, 350, 74, 0.9)
    for (const gate of swarm.gates) if (gate.taken === 0 && this.isNear(gate.y)) for (const x of [-132, -24, 24, 132]) this.flat(shadow, x, gate.y - 8, 54, 40, 0.8)
    if (this.isNear(swarm.sealY)) this.flat(shadow, 0, swarm.sealY - 12, 360, 70, 0.9)
    for (const cord of swarm.cords) if (this.isNear(cord.y)) {
      if (cord.isCut || cord.y - swarm.y > 260) continue
      // Spikes that still hold glow, more so when the swarm would lose spirits to them.
      const from = this.camera.see(-150, cord.y), to = this.camera.see(150, cord.y)
      this.g.globalCompositeOperation = 'lighter'
      this.between(tint('tether', LIME, 2), from, to, 22 * from.scale, (swarm.isLinked ? 0.25 : 0.55) + 0.2 * Math.sin(time * 9))
      this.g.globalCompositeOperation = 'source-over'
    }
    if (swarm.count > 0) {
      if (swarm.form) {
        const wide = (swarm.radius + 15) * 2.55, turn = { air: 2.4, fire: 0.5, earth: 0.22, lightning: Math.floor(time * 11) * 1.7 / Math.max(time, 0.1) }[swarm.form]
        this.flat(picture('rim-' + swarm.form, 2), swarm.x, swarm.y, wide, wide, 0.72 + swarm.level * 0.09, time * turn)
      }
      const size = (swarm.radius + 12) * 2.1, color = TINT[swarm.form || 'none']
      this.flat(tint('aura-' + this.aura, color, 2), swarm.x, swarm.y, size, size, swarm.isLinked ? 1 : 0.4, time * (swarm.isLinked ? 1.6 : 0.3))
    }
    for (const flame of swarm.fires) {
      // The flames flicker, because the picture is mirrored several times a second.
      this.stand('scorch', flame.x, flame.y, flame.radius * (2.75 + 0.12 * Math.sin(time * 13)) / 144, Math.min(1, flame.left * 2.2), 0, (Math.floor(time * 9) + flame.id) % 2 ? 1 : -1)
    }
    for (const flash of this.flashes) if (flash.kind === 'sweep' && flash.age >= 0) {
      const share = Math.min(1, flash.age / flash.seconds), wide = flash.size * (0.7 + 0.6 * share)
      this.flat(picture('gust', 2), flash.x + (flash.toX - flash.x) * share, flash.y + (flash.toY - flash.y) * share, wide, wide * 0.61, Math.min(1, (1 - share) * 2.5))
    }
    for (const flash of this.flashes) if (flash.kind === 'ward') {
      const share = Math.min(1, flash.age / flash.seconds), size = flash.size * (0.35 + 0.65 * (1 - (1 - share) ** 3))
      this.stand('ward', flash.x, flash.y, size * 1.2 / 230, Math.min(1, (1 - share) * 2))
    }
    // Where an ember will land.
    for (const ember of swarm.embers) this.flat(tint('circle', TINT.fire, 2), ember.x, ember.y, ember.radius * 2, ember.radius * 2, 0.7, time * 2)
    for (const gust of swarm.gusts) {
      const wide = gust.half * 2.5
      for (const [back, alpha] of [[34, 0.25], [17, 0.5], [0, 1]]) this.flat(picture('gust', 2), gust.x, gust.y - back, wide * (1 - back * 0.006), wide * 0.61, alpha * Math.min(1, gust.left / 60))
    }
    for (const blast of swarm.blasts) {
      const size = blast.radius * 2.15, share = 1 - blast.left / blast.warn
      this.flat(picture('target', 2), blast.x, blast.y, size, size, 0.95, time)
      this.flat(tint('fill', LIME, 2), blast.x, blast.y, size * share, size * share, 0.42)
    }
  }

  isNear(y) { return y > this.camera.y - 130 && y < this.camera.y + 1450 }

  drawStanding(swarm) {
    const camera = this.camera, items = []
    const add = (y, draw, isBridge) => { if (isBridge || this.isNear(y)) items.push([y, draw]) }
    this.addRailing(add, swarm)
    for (const gate of swarm.gates) {
      for (const side of [-1, 1]) add(gate.y, () => {
        const form = side < 0 ? gate.left : gate.right, share = gate.taken === 0 ? 1 : 0.45 * clamp(1 - (swarm.y - gate.y) / 60, 0, 1)
        if (share === 0) return
        this.stand(GATE[form].picture, side * 78, gate.y, 0.92, share)
        if (gate.taken === 0) this.gateLight(form, side * 78, gate.y, swarm.form === form && swarm.level < CONFIG.form.maxLevel || gate.risk === side, gate.risk === side)
      })
    }
    for (const cord of swarm.cords) add(cord.y, () => this.stand(cord.isCut ? 'cordcut' : 'cord', 0, cord.y, 1, 1, 0, 1, undefined, 1))
    for (const wall of swarm.walls) add(wall.y, () => {
      if (wall.hp <= 0) return this.stand('wallbroken', 0, wall.y, 1, 0.75)
      const share = wall.hp / wall.maxHp, state = share > 0.66 ? 0 : share > 0.3 ? 1 : 2, glow = this.glowOf('wall' + wall.y)
      const x = Math.sin(this.time * 90) * glow * 2.2
      this.stand('wall' + state, x, wall.y)
      this.strikeLight('wall' + state, x, wall.y, glow * 0.38)
      // Fire eats its way along the planks. Other forms only leave a few embers in the cracks.
      const flames = Math.round((1 - share) * (swarm.form === 'fire' ? 11 : 3)), beat = Math.floor(this.time * 10)
      for (let i = 0; i < flames; i++) this.stand('flame', (placeNumber(i, 31) - 0.5) * 280, wall.y, 0.8 + placeNumber(i + beat, 32) * 0.5, 0.95, 6 + placeNumber(i, 33) * 30, (i + beat) % 2 ? 1 : -1)
      if (wall.y - swarm.y < 210 && wall.y > swarm.y - 40) this.bar(0, wall.y, 100, 130, share, share > 0.3 ? '#ffd27a' : '#ff8a5c', 'fire')
    })
    for (const enemy of swarm.enemies) {
      const name = enemy.isChief ? 'oni' : enemy.kind, art = ART[name]
      add(enemy.y, () => {
        const phase = this.time * (enemy.kind === 'imp' ? 9 : 2.5) + enemy.id * 1.7
        const thrown = Math.min(1, Math.hypot(enemy.slideX, enemy.slideY) / 420), stretch = 1 + thrown * 0.35
        // Whoever is thrown leaves the ground for a moment.
        const lift = thrown * 24 + (enemy.kind === 'imp' ? Math.abs(Math.sin(phase)) * 7 : enemy.kind === 'hexer' ? 8 + Math.sin(phase) * 4 : enemy.warn > 0 ? 10 : 0)
        this.flat(picture('shadow', 2), enemy.x, enemy.y, art[0], art[0], 0.8)
        const flip = enemy.x > swarm.x ? 1 : -1, glow = this.glowOf(enemy.id), size = 1 + glow * 0.08
        this.stand(name, enemy.x, enemy.y, size, 1, lift, flip, undefined, stretch)
        this.strikeLight(name, enemy.x, enemy.y, glow * 0.42, size, lift, flip)
        if (enemy.held > 0) {
          this.g.globalCompositeOperation = 'lighter'
          this.stand('grid', enemy.x, enemy.y, Math.max(0.62, art[1] / 112), 0.9, 50 * art[1] / 112, Math.floor(this.time * 14) % 2 ? 1 : -1)
          this.g.globalCompositeOperation = 'source-over'
        }
        const isBlocking = enemy.kind === 'brute' && enemy.isAwake && enemy.y - swarm.y < 200
        if (enemy.kind !== 'imp' && (isBlocking || enemy.hp < enemy.maxHp)) this.bar(enemy.x, enemy.y, art[1] * 0.95, art[0] * 0.7, enemy.hp / enemy.maxHp, LIME, enemy.kind === 'brute' ? 'earth' : '')
      })
    }
    for (const flash of this.flashes) if (flash.kind === 'slab' && flash.age >= 0) add(flash.y, () => {
      const share = Math.min(1, flash.age / flash.seconds)
      this.stand(flash.name ?? (flash.x > 0 ? 'slab' : 'slab-low'), flash.x, flash.y, flash.size * Math.min(1, share * 6) * (share > 0.6 ? 1 - (share - 0.6) * 1.6 : 1), Math.min(1, (1 - share) * 3))
    })
    if (swarm.y > swarm.arena - 1400) {
      add(swarm.shrine.y, () => this.stand('shrine', 0, swarm.shrine.y, 1.1))
      add(swarm.sealY, () => {
        const glow = this.glowOf('seal'), x = Math.sin(this.time * 90) * glow * 2, name = 'seal' + swarm.cracks
        this.stand(name, x, swarm.sealY, 1, 0.94 + 0.06 * Math.sin(this.time * 4))
        this.strikeLight(name, x, swarm.sealY, glow * 0.3)
      })
    }
    // The freed shrine opens for the swarm that bursts through it.
    const passed = swarm.passed
    if (passed && swarm.y < passed.shrineY) {
      add(passed.shrineY, () => this.stand('shrinefree', 0, passed.shrineY, 1.1, clamp((passed.shrineY - swarm.y) / 90, 0, 1)))
      add(passed.sealY, () => this.stand('sealbroken', 0, passed.sealY))
    }
    if (swarm.form && swarm.form !== 'lightning') this.drawTrails(swarm, add)
    const name = `spirit-${this.skin}-${swarm.form || 'none'}`
    const isBurst = swarm.phase === 'burst'
    for (const spirit of swarm.spirits) add(spirit.y, () => {
      const y = spirit.y, lift = (isBurst ? 12 : 3) + Math.sin(this.time * 5 + spirit.id * 2.1) * 2.5, size = 0.86 + spirit.id % 5 * 0.055, shape = this.shapeOf(spirit, swarm)
      this.stand(name, spirit.x + shape.x, y, size * shape.high, swarm.calm > 0 && !isBurst && Math.sin(this.time * 24) > 0.3 ? 0.4 : 1, lift + shape.lift, 1, this.density * 1.2, shape.wide / shape.high)
      if (spirit.armor > 0) this.stand('armor' + Math.min(2, spirit.armor), spirit.x + shape.x, y, size * shape.high, 0.9, 13 + lift + shape.lift, 1, undefined, shape.wide / shape.high)
    })
    items.sort((a, b) => b[0] - a[0])
    for (const item of items) item[1]()
  }

  /// White light over something that was just hit.
  strikeLight(name, x, y, alpha, size = 1, lift = 0, flip = 1) {
    if (alpha < 0.03) return
    this.g.globalCompositeOperation = 'lighter'
    this.stand('white-' + name, x, y, size, alpha, lift, flip)
    this.g.globalCompositeOperation = 'source-over'
  }

  /// A pulsing ring and rising sparks. Two arrows mean that this gate makes the present form stronger.
  gateLight(form, x, y, isStronger, isRisky) {
    const g = this.g, at = this.camera.see(x, y), beat = 0.5 + 0.5 * Math.sin(this.time * 3 + x), clear = this.camera.clear(y)
    g.globalCompositeOperation = 'lighter'
    const seal = GATE[form], size = (seal.wide + beat * seal.wide * 0.2) * at.scale
    g.globalAlpha = (0.35 + beat * 0.3) * clear
    g.drawImage(tint('circle', TINT[form], 2), at.x - size / 2, at.y - seal.up * at.scale - size / 2, size, size)
    for (let i = 0; i < 6; i++) {
      const rise = (this.time * 0.7 + i / 6) % 1, wide = 13 * at.scale
      g.globalAlpha = Math.sin(rise * Math.PI) * clear
      g.drawImage(tint('spark', PALE[form], 3), at.x + (placeNumber(i, 41) - 0.5) * 84 * at.scale - wide / 2, at.y - rise * 100 * at.scale, wide, wide)
    }
    g.globalCompositeOperation = 'source-over'
    g.globalAlpha = clear
    // The sign of the attack hangs on the beam.
    for (const [image, wide] of [[tint('fill', NIGHT, 2), 34], [picture('emblem-' + form, 3), 27]]) g.drawImage(image, at.x - wide / 2 * at.scale, at.y - (92 + wide / 2) * at.scale, wide * at.scale, wide * at.scale)
    if (form === 'lightning') {
      // Arcs crackle over the pillars and the beam.
      g.globalCompositeOperation = 'lighter'
      const beat = Math.floor(this.time * 12)
      for (let i = 0; i < 3; i++) {
        const place = k => ({ x: at.x + (placeNumber(beat + i * 5, k) - 0.5) * 130 * at.scale, y: at.y - (14 + placeNumber(beat + i * 5, k + 1) * 104) * at.scale })
        this.between(picture(beat + i & 1 ? 'zigzag' : 'chain', 2), place(81), place(83), 34 * at.scale, 0.85 * clear)
      }
      g.globalCompositeOperation = 'source-over'
      g.globalAlpha = clear
    }
    if (isRisky) {
      // The price of this side stands on its planks.
      const size = 27 * at.scale
      g.font = `700 ${size}px ui-serif, "New York", Georgia, serif`
      g.textAlign = 'center'
      g.lineJoin = 'round'
      g.lineWidth = size * 0.24
      g.strokeStyle = NIGHT
      g.fillStyle = '#ff8f8f'
      const price = `−${Math.round(CONFIG.cycle.toll * 100)}%`
      g.strokeText(price, at.x, at.y - 8 * at.scale)
      g.fillText(price, at.x, at.y - 8 * at.scale)
    }
    if (!isStronger) return
    g.strokeStyle = PALE[form]
    g.lineCap = g.lineJoin = 'round'
    g.lineWidth = 4 * at.scale
    for (const up of [140, 151]) { const top = at.y - (up + beat * 5) * at.scale; g.beginPath(); g.moveTo(at.x - 12 * at.scale, top + 9 * at.scale); g.lineTo(at.x, top); g.lineTo(at.x + 12 * at.scale, top + 9 * at.scale); g.stroke() }
  }

  /// Air leaves streaks behind each spirit, fire leaves tongues of flame that rise, and earth kicks up dust.
  drawTrails(swarm, add) {
    const isAir = swarm.form === 'air', image = tint('streak', TINT.air, 2)
    swarm.spirits.forEach((spirit, i) => {
      if (isAir) add(spirit.y + 0.1, () => {
        const from = this.camera.see(spirit.x, spirit.y), long = 56 + 16 * Math.sin(this.time * 13 + i * 2)
        const to = this.camera.see(spirit.x + (spirit.x - swarm.targetX) * 0.12, spirit.y - long)
        from.y -= 11 * from.scale; to.y -= 6 * to.scale
        this.between(image, from, to, 13 * from.scale, 0.75)
      })
      else if (swarm.form === 'earth') {
        if (i % 3 === 0) add(spirit.y - 1, () => {
          const age = (this.time * 1.7 + i * 0.37) % 1, size = 12 + age * 20
          this.flat(tint('glow', '#d9b98a', 1), spirit.x + Math.sin(i * 2.4) * 8, spirit.y - 8 - age * 22, size, size, 0.6 * (1 - age))
        })
      } else if (i % 2 === 0) add(spirit.y + 0.1, () => this.stand('flame', spirit.x, spirit.y, 0.75 + 0.2 * Math.sin(this.time * 17 + i), 0.55, 20, (Math.floor(this.time * 9) + i) % 2 ? 1 : -1))
    })
  }

  /// `weak` is the form that hurts it most. Its sign stands beside the bar.
  bar(x, y, up, width, share, color, weak = '') {
    const at = this.camera.see(x, y), g = this.g, wide = width * at.scale, top = at.y - up * at.scale
    g.globalAlpha = this.camera.clear(y)
    g.fillStyle = '#0b0820e0'
    g.beginPath(); g.roundRect(at.x - wide / 2 - 2, top - 2, wide + 4, 10, 5); g.fill()
    g.fillStyle = color
    g.beginPath(); g.roundRect(at.x - wide / 2, top, Math.max(6, wide * clamp(share, 0, 1)), 6, 3); g.fill()
    if (!weak) return
    g.fillStyle = '#0b0820e0'
    g.beginPath(); g.arc(at.x - wide / 2 - 9, top + 3, 11, 0, 7); g.fill()
    g.drawImage(picture('emblem-' + weak, 2), at.x - wide / 2 - 18, top - 6, 18, 18)
  }

  between(image, from, to, wide, alpha) {
    const g = this.g, dx = to.x - from.x, dy = to.y - from.y
    g.globalAlpha = alpha
    g.save()
    g.translate(from.x, from.y)
    g.rotate(Math.atan2(dy, dx))
    g.drawImage(image, 0, -wide / 2, Math.sqrt(dx * dx + dy * dy), wide)
    g.restore()
  }

  drawEffects(swarm, dt) {
    const g = this.g, camera = this.camera
    g.globalCompositeOperation = 'lighter'
    this.linkGlow = clamp(this.linkGlow + (swarm.isLinked ? 8 : -6) * dt, 0, 1)
    const isReady = swarm.isHeld && swarm.spread < 0.4 && swarm.count >= CONFIG.link.least && swarm.energy > CONFIG.link.ignite
    this.readyGlow = clamp((this.readyGlow ?? 0) + (isReady ? 5 : -6) * dt, 0, 1)
    const glow = Math.max(this.linkGlow, this.readyGlow * 0.3)
    if (glow > 0) {
      // The outermost spirits hold a net of light: thin while the link is charged, bright while it cuts.
      const form = swarm.form || 'none', core = tint('tether', '#ffffff', 2), rim = tint('rope', DEEP[form], 2), halo = tint('thread', TINT[form], 2)
      const far = spirit => { const dx = spirit.x - swarm.x, dy = spirit.y - swarm.y; return { spirit, dx, dy, turn: Math.atan2(dy, dx) } }
      const knots = swarm.spirits.slice(-14).map(far).sort((a, b) => a.turn - b.turn)
      const places = knots.map(knot => { const at = camera.see(swarm.x + knot.dx * 1.16, swarm.y + knot.dy * 1.16); at.y -= 22 * at.scale; return at })
      const join = (from, to, wide, alpha) => {
        g.globalCompositeOperation = 'source-over'
        this.between(rim, from, to, wide * from.scale, alpha)
        g.globalCompositeOperation = 'lighter'
        this.between(halo, from, to, wide * 2.2 * from.scale, alpha * 0.55)
        this.between(core, from, to, wide * 1.1 * from.scale, alpha)
      }
      for (const step of [5, 1]) for (let i = 0; i < places.length; i++) {
        join(places[i], places[(i + step) % places.length], step === 1 ? 6.5 : 3, glow * (step === 1 ? 1 : 0.4) * (0.8 + 0.2 * Math.sin(this.time * 16 + i * 1.3)))
      }
      for (const at of places) {
        const size = 17 * at.scale
        g.globalAlpha = glow
        g.drawImage(tint('spark', PALE[form], 3), at.x - size / 2, at.y - size / 2, size, size)
      }
      // It reaches for whatever it burns.
      if (this.linkGlow > 0 && swarm.phase === 'ritual' && swarm.sealY - swarm.y < swarm.radius + CONFIG.link.sight) {
        places.slice().sort((a, b) => a.y - b.y).slice(0, 5).forEach((from, i) => {
          const at = camera.see(swarm.x + (i - 2) * 34 + Math.sin(this.time * 9 + i) * 10, swarm.sealY)
          at.y -= (46 + i % 2 * 30) * at.scale
          join(from, at, 8, this.linkGlow * (0.75 + 0.25 * Math.sin(this.time * 24 + i * 2)))
        })
      }
      let left = 9
      if (this.linkGlow > 0) for (const enemy of swarm.enemies) {
        if (left === 0 || !enemy.isAwake || !swarm.isWithin(enemy, swarm.radius + CONFIG.link.reach + CONFIG[enemy.kind].radius)) continue
        const at = camera.see(enemy.x, enemy.y)
        at.y -= 14 * at.scale
        const near = places.reduce((best, one) => (one.x - at.x) ** 2 + (one.y - at.y) ** 2 < (best.x - at.x) ** 2 + (best.y - at.y) ** 2 ? one : best, places[0])
        if (near) join(near, at, 7, this.linkGlow * (0.75 + 0.25 * Math.sin(this.time * 22 + left--)))
      }
    }
    if (swarm.form === 'lightning' && swarm.count > 1) {
      // Arcs jump between spirits, a few new ones several times a second.
      const beat = Math.floor(this.time * 13)
      // Right after the gate the whole swarm crackles.
      const fresh = this.bump?.kind === 'lightning' ? Math.max(0, 1 - this.bump.age / 0.9) : 0
      for (let i = 0; i < 3 + swarm.level * 2 + Math.ceil(fresh * 3); i++) {
        const from = swarm.spirits[Math.floor(placeNumber(beat + i * 7, 51) * swarm.count)], to = swarm.spirits[Math.floor(placeNumber(beat + i * 7, 52) * swarm.count)]
        if (from === to) continue
        const a = camera.see(from.x, from.y), b = camera.see(to.x, to.y)
        a.y -= 15 * a.scale; b.y -= 15 * b.scale
        this.between(picture((i + beat) % 2 ? 'zigzag' : 'chain', 2), a, b, 36 * a.scale, 0.95)
      }
    }
    if (swarm.form === 'fire') for (let i = 0; i < 8 + swarm.level * 4; i++) {
      const rise = (this.time * (0.8 + placeNumber(i, 61) * 0.6) + placeNumber(i, 62)) % 1, turn = i * 2.4, far = swarm.radius * Math.sqrt(placeNumber(i, 63))
      const at = camera.see(swarm.x + Math.cos(turn) * far, swarm.y + Math.sin(turn) * far * 0.8), size = 14 * at.scale
      g.globalAlpha = 1 - rise
      g.drawImage(tint('spark', '#ffb060', 3), at.x + Math.sin(this.time * 4 + i) * 6 - size / 2, at.y - (14 + rise * 62) * at.scale, size, size)
    }
    g.globalCompositeOperation = 'source-over'
    for (const ember of swarm.embers) {
      const share = 1 - ember.left / CONFIG.power.fire.flight, at = camera.see(ember.fromX + (ember.x - ember.fromX) * share, ember.fromY + (ember.y - ember.fromY) * share)
      at.y -= (20 + 340 * share * (1 - share)) * at.scale
      // The burning head goes first, so it looks along its way.
      const late = share + 0.03, next = camera.see(ember.fromX + (ember.x - ember.fromX) * late, ember.fromY + (ember.y - ember.fromY) * late)
      next.y -= (20 + 340 * late * (1 - late)) * next.scale
      const name = swarm.embers.length > 1 ? 'volley' : 'ember', wide = ART[name][0] * 1.05 * at.scale, high = ART[name][1] * 1.05 * at.scale
      g.globalAlpha = 1
      g.save()
      g.translate(at.x, at.y)
      g.rotate(Math.atan2(next.y - at.y, next.x - at.x))
      g.drawImage(picture(name, 3), -wide * 0.8, -high / 2, wide, high)
      g.restore()
    }
    g.globalCompositeOperation = 'lighter'
    for (const soul of swarm.souls) if (this.isNear(soul.y)) {
      const at = camera.see(soul.x, soul.y), size = 30 * at.scale
      if (soul.isCaught) {
        // A bright tail while it flies back into the swarm.
        const dx = soul.x - swarm.x, dy = soul.y - swarm.y, far = Math.max(1, Math.sqrt(dx * dx + dy * dy)), tail = camera.see(soul.x + dx / far * 46, soul.y + dy / far * 46)
        tail.y -= 13 * tail.scale
        this.between(tint('streak', '#fff3b8', 2), { x: at.x, y: at.y - 13 * at.scale }, tail, 15 * at.scale, 0.9)
      }
      g.globalAlpha = Math.min(1, CONFIG.soul.life - soul.age)
      g.drawImage(tint('soul', '#fff3b8', 2), at.x - size / 2, at.y - size * (0.9 + 0.15 * Math.sin(this.time * 6 + soul.id)), size, size)
    }
    for (const flash of this.flashes) {
      flash.age += dt
      if (flash.age < 0) continue
      const share = Math.min(1, flash.age / flash.seconds), at = camera.see(flash.x, flash.y)
      if (flash.kind === 'art') {
        const x = flash.x + (flash.toX - flash.x) * share, y = flash.y + (flash.toY - flash.y) * share, to = flash.isBound ? camera.see(swarm.x, swarm.y) : camera.see(x, y)
        const size = flash.size * (0.65 + 0.35 * (1 - (1 - share) ** 3)) * to.scale, [wide, high] = ART[flash.name]
        g.globalCompositeOperation = flash.isLight ? 'lighter' : 'source-over'
        g.globalAlpha = Math.min(1, (1 - share) * 2.2)
        g.save()
        g.translate(to.x, to.y - flash.up * to.scale)
        g.rotate(flash.turn + flash.spin * share)
        g.drawImage(picture(flash.name, 3), -wide * size / 2, -high * size / 2, wide * size, high * size)
        g.restore()
        g.globalCompositeOperation = 'lighter'
      } else if (flash.kind === 'dart') {
        // Darts of wind fly to what they hit.
        const to = camera.see(flash.toX, flash.toY), x = at.x + (to.x - at.x) * share, y = at.y - 12 * at.scale + (to.y - 14 * to.scale - at.y + 12 * at.scale) * share, wide = 46 * at.scale
        g.globalAlpha = Math.min(1, (1 - share) * 3)
        g.save()
        g.translate(x, y)
        g.rotate(Math.atan2(to.y - at.y, to.x - at.x))
        g.drawImage(picture('dart', 2), -wide * 0.7, -wide * 0.225, wide, wide * 0.45)
        g.restore()
      } else if (flash.kind === 'slash' || flash.kind === 'bolt') {
        const to = camera.see(flash.toX, flash.toY)
        at.y -= 12 * at.scale; to.y -= 14 * to.scale
        this.between(flash.kind === 'bolt' ? picture(flash.toX > flash.x ? 'chain' : 'zigzag', 2) : tint('slash', flash.color, 2), at, to, (flash.wide ?? 6) * at.scale, 1 - share)
      } else if (flash.kind === 'slab' || flash.kind === 'ward' || flash.kind === 'sweep') {
        // These lie and stand between the others, see drawFlat and drawStanding.
      } else if (flash.kind === 'mote') {
        const out = 1 - (1 - share) ** 2, to = camera.see(flash.x + (flash.toX - flash.x) * out, flash.y + (flash.toY - flash.y) * out), size = flash.size * (1.2 - share * 0.6) * to.scale
        g.globalAlpha = 1 - share
        g.drawImage(tint('spark', flash.color, 3), to.x - size / 2, to.y - (12 + Math.sin(share * Math.PI) * 20) * to.scale - size / 2, size, size)
      } else if (flash.kind === 'shard') {
        const to = camera.see(flash.x + (flash.toX - flash.x) * share, flash.y + (flash.toY - flash.y) * share), size = flash.size * to.scale
        g.globalCompositeOperation = 'source-over'
        g.globalAlpha = Math.min(1, (1 - share) * 2.5)
        g.save()
        g.translate(to.x, to.y - (20 + 4 * flash.lift * share * (1 - share)) * to.scale)
        g.rotate(flash.turn * flash.age)
        g.drawImage(!flash.color ? picture('shard', 2) : tint('shard', flash.color, 2), -size / 2, -size / 2, size, size)
        g.restore()
        g.globalCompositeOperation = 'lighter'
      } else if (flash.kind === 'flame') {
        this.stand('flame', flash.x, flash.y, flash.size * (0.7 + share * 0.5), 1 - share, 8 + share * 16, flash.x > flash.toX ? 1 : -1)
      } else if (flash.kind === 'pop') {
        const size = flash.size * (0.5 + share) * at.scale
        g.globalAlpha = (1 - share) * 0.9
        g.drawImage(tint('glow', flash.color, 2), at.x - size / 2, at.y - 12 * at.scale - size / 2, size, size)
      } else {
        const size = flash.size * (0.2 + 0.8 * share)
        this.flat(tint('circle', flash.color, 2), flash.x, flash.y, size, size, 1 - share)
      }
    }
    g.globalCompositeOperation = 'source-over'
    this.flashes = this.flashes.filter(flash => flash.age < flash.seconds)
  }

  /// Numbers pop up, rise and fade.
  drawWords(dt) {
    const g = this.g, camera = this.camera
    for (const word of this.words) {
      word.age += dt
      const at = camera.see(word.x, word.y), pop = 1 + 0.5 * Math.max(0, 1 - word.age * 8)
      g.globalAlpha = clamp(2.6 - word.age * 3, 0, 1)
      g.font = `700 ${word.size * at.scale * pop}px ui-serif, "New York", Georgia, serif`
      g.textAlign = 'center'
      g.lineWidth = word.size * 0.17 * at.scale
      g.strokeStyle = '#0b1220'
      g.lineJoin = 'round'
      g.strokeText(word.text, at.x, at.y - (30 + word.age * 50) * at.scale)
      g.fillStyle = word.color
      g.fillText(word.text, at.x, at.y - (30 + word.age * 50) * at.scale)
    }
    this.words = this.words.filter(word => word.age < 0.87)
  }
}
