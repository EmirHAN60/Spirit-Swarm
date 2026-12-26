// Draws a swarm and its path. Sources/Rendering does the same with SpriteKit.
const EYE = 820, TILT = 1.32, ROW = 64

class Camera {
  constructor() { this.y = -150; this.shake = 0 }
  fit(width, height, top, bottom) {
    this.width = width
    this.height = height
    this.unit = Math.min(width / 326, height / 610)
    this.base = height - bottom - 34 * this.unit
  }
  aim(swarm, dt, isNew) {
    const goal = swarm.phase === 'path' || swarm.y < swarm.arena ? swarm.y - 128 : swarm.arena - 84
    this.y += (goal - this.y) * (isNew ? 1 : Math.min(1, dt * 5))
    this.shake = Math.max(0, this.shake - dt * 3)
  }
  see(x, y) {
    const far = Math.max(-240, y - this.y), scale = EYE / (EYE + far) * this.unit
    return { x: this.width / 2 + x * scale, y: this.base - far * scale * TILT, scale }
  }
}

const pictures = {}
function picture(name, density) {
  const key = name + '@' + density
  return pictures[key] ??= paint(name, density)
}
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
  }

  fit(width, height, density, top, bottom) {
    this.density = density
    this.canvas.width = Math.round(width * density)
    this.canvas.height = Math.round(height * density)
    this.camera.fit(width, height, top, bottom)
    const g = this.g
    const ground = g.createLinearGradient(0, 0, 0, height)
    ground.addColorStop(0, '#1d2c4a'); ground.addColorStop(0.3, '#173a42'); ground.addColorStop(1, '#123530')
    this.ground = ground
    const mist = g.createLinearGradient(0, 0, 0, height * 0.42)
    mist.addColorStop(0, '#24345cff'); mist.addColorStop(0.35, '#27406ab0'); mist.addColorStop(1, '#27406a00')
    this.mist = mist
  }

  reset() { this.flashes = []; this.words = []; this.isNew = true }

  /// Turns what happened in the rules into short effects.
  note(events, swarm) {
    for (const event of events) {
      const { kind, x, y } = event
      if (kind === 'hit' && this.flashes.length < 70) this.flash('slash', event.from[0], event.from[1], 0.14, { toX: x, toY: y, color: TINT[swarm.form || 'none'] })
      if (kind === 'bolt') this.flash('bolt', event.from[0], event.from[1], 0.18, { toX: x, toY: y, color: '#e2d2ff' })
      if (kind === 'kill') this.flash('pop', x, y, 0.35, { color: LIME, size: event.enemy === 'brute' ? 90 : 38 })
      if (kind === 'fade') this.flash('pop', x, y, 0.4, { color: '#ffffff', size: 26 })
      if (kind === 'block') this.flash('pop', x, y, 0.25, { color: TINT.earth, size: 22 })
      if (kind === 'blast') { this.flash('pop', x, y, 0.4, { color: LIME, size: event.radius * 2.6 }); this.camera.shake = 1 }
      if (kind === 'shift') { this.flash('ring', x, y, 0.6, { color: TINT[event.form], size: 260 }); this.say(`+${event.added}`, x, y + 30, TINT[event.form], 30) }
      if (kind === 'obelisk') this.flash('ring', x, y, 0.8, { color: TINT[event.form], size: 320 })
      if (kind === 'cut') this.flash('ring', x, y, 0.4, { color: '#ffffff', size: 200 })
      if (kind === 'wall') { this.camera.shake = 1; for (let i = -2; i <= 2; i++) this.flash('pop', i * 60, y, 0.5, { color: TINT.fire, size: 80 }) }
      if (kind === 'born') this.flash('pop', x, y, 0.3, { color: TINT[swarm.form || 'none'], size: 34 })
      if (kind === 'open' || kind === 'won') { this.camera.shake = 1.6; this.flash('ring', x, y, 1, { color: '#ffffff', size: 460 }) }
    }
  }
  flash(kind, x, y, seconds, extra) { this.flashes.push({ kind, x, y, age: 0, seconds, ...extra }) }
  say(text, x, y, color, size) { this.words.push({ text, x, y, color, size, age: 0 }) }

  draw(swarm, dt) {
    const g = this.g, camera = this.camera
    this.time += dt
    camera.aim(swarm, dt, this.isNew)
    this.isNew = false
    g.setTransform(this.density, 0, 0, this.density, 0, 0)
    g.globalAlpha = 1
    g.fillStyle = this.ground
    g.fillRect(0, 0, camera.width, camera.height)
    if (camera.shake > 0) g.translate(Math.sin(this.time * 71) * camera.shake * 4, Math.cos(this.time * 83) * camera.shake * 3)
    this.drawPath(swarm)
    this.drawFlat(swarm)
    this.drawStanding(swarm)
    this.drawEffects(swarm, dt)
    g.setTransform(this.density, 0, 0, this.density, 0, 0)
    g.globalAlpha = 1
    g.fillStyle = this.mist
    g.fillRect(0, 0, camera.width, camera.height * 0.42)
  }

  /// A picture that lies flat on the ground: its height shrinks with the view.
  flat(image, x, y, width, height, alpha = 1, turn = 0) {
    const at = this.camera.see(x, y), g = this.g
    g.globalAlpha = alpha
    g.save()
    g.translate(at.x, at.y)
    g.scale(at.scale, at.scale * 0.62)
    if (turn) g.rotate(turn)
    g.drawImage(image, -width / 2, -height / 2, width, height)
    g.restore()
  }

  stand(name, x, y, size = 1, alpha = 1, lift = 0, flip = 1, density = this.density * 1.3) {
    const at = this.camera.see(x, y), [width, height, foot] = ART[name], scale = at.scale * size
    if (at.y - height * scale > this.camera.height || at.y < -60) return
    this.g.globalAlpha = alpha
    const image = picture(name, density)
    if (flip < 0) {
      this.g.save()
      this.g.translate(at.x, 0)
      this.g.scale(-1, 1)
      this.g.drawImage(image, -width * scale / 2, at.y - height * scale * foot - lift * scale, width * scale, height * scale)
      this.g.restore()
    } else this.g.drawImage(image, at.x - width * scale / 2, at.y - height * scale * foot - lift * scale, width * scale, height * scale)
  }

  drawPath() {
    const camera = this.camera, first = Math.floor((camera.y - 140) / ROW)
    for (let row = first + 24; row >= first; row--) {
      const low = camera.see(0, row * ROW), high = camera.see(0, (row + 1) * ROW), scale = (low.scale + high.scale) / 2
      this.g.globalAlpha = 1
      this.g.drawImage(picture('path' + (row & 1), this.density), low.x - 170 * scale, high.y, 340 * scale, low.y - high.y + 0.7)
    }
  }

  drawFlat(swarm) {
    const time = this.time
    for (const cord of swarm.cords) if (this.isNear(cord.y)) this.stand(cord.isCut ? 'cordcut' : 'cord', 0, cord.y)
    if (swarm.count > 0) {
      const size = (swarm.radius + 12) * 2.1, color = TINT[swarm.form || 'none']
      this.flat(tint('aura-' + this.aura, color, 2), swarm.x, swarm.y, size, size, swarm.isLinked ? 1 : 0.55, time * (swarm.isLinked ? 1.6 : 0.3))
    }
    if (swarm.y > swarm.arena - 1300) {
      for (const obelisk of swarm.obelisks) {
        const image = tint('circle', TINT[obelisk.form], 2), size = CONFIG.ritual.circle * 2.15
        this.flat(image, obelisk.x, obelisk.y, size, size, obelisk.isLit ? 0.3 : 0.8, time * 0.3)
        if (obelisk.charge > 0 && !obelisk.isLit) {
          const full = size * Math.sqrt(obelisk.charge / CONFIG.ritual.need)
          this.flat(tint('fill', TINT[obelisk.form], 2), obelisk.x, obelisk.y, full, full, 0.5)
        }
      }
    }
    for (const blast of swarm.blasts) {
      const size = blast.radius * 2.15, share = 1 - blast.left / blast.warn
      this.flat(picture('target', 2), blast.x, blast.y, size, size, 0.95, time)
      this.flat(picture('fill', 2), blast.x, blast.y, size * share, size * share, 0.42)
    }
  }

  isNear(y) { return y > this.camera.y - 130 && y < this.camera.y + 1450 }

  drawStanding(swarm) {
    const camera = this.camera, items = []
    const add = (y, draw) => { if (this.isNear(y)) items.push([y, draw]) }
    const first = Math.floor((camera.y - 140) / 58)
    for (let i = first; i < first + 27; i++) {
      for (const side of [-1, 1]) {
        const pick = placeNumber(i, side + 2), out = placeNumber(i, side + 9), y = i * 58 + out * 30
        const name = pick < 0.34 ? 'tree0' : pick < 0.62 ? 'tree1' : pick < 0.74 ? 'stone' : pick < 0.86 ? 'mushrooms' : 'fern'
        const x = side * (name.startsWith('tree') ? 218 + out * 50 : 184 + out * 16)
        add(y, () => this.stand(name, x, y, name.startsWith('tree') ? 1.15 + pick : 1, 1, 0, side))
      }
    }
    for (const gate of swarm.gates) {
      for (const side of [-1, 1]) add(gate.y, () => this.stand('gate-' + (side < 0 ? gate.left : gate.right), side * 76, gate.y, 1, gate.taken === 0 ? 1 : gate.taken === side ? 0.25 : 0.5))
    }
    for (const wall of swarm.walls) add(wall.y, () => {
      this.stand(wall.hp > 0 ? 'wall' : 'wallbroken', 0, wall.y, 1, wall.hp > 0 ? 1 : 0.3)
      if (wall.hp > 0 && wall.hp < wall.maxHp) this.bar(0, wall.y, 84, 120, wall.hp / wall.maxHp, LIME)
    })
    for (const enemy of swarm.enemies) {
      const art = ART[enemy.kind]
      add(enemy.y, () => {
        const phase = this.time * (enemy.kind === 'imp' ? 9 : 2.5) + enemy.id * 1.7
        const lift = enemy.kind === 'imp' ? Math.abs(Math.sin(phase)) * 7 : enemy.kind === 'hexer' ? 8 + Math.sin(phase) * 4 : enemy.warn > 0 ? 10 : 0
        this.flat(picture('shadow', 2), enemy.x, enemy.y, art[0], art[0], 0.8)
        this.stand(enemy.kind, enemy.x, enemy.y, 1, 1, lift, enemy.x > swarm.x ? 1 : -1)
        if (enemy.kind !== 'imp' && enemy.hp < enemy.maxHp) this.bar(enemy.x, enemy.y, art[1] * 0.95, art[0] * 0.6, enemy.hp / enemy.maxHp, LIME)
      })
    }
    if (swarm.y > swarm.arena - 1400) {
      for (const obelisk of swarm.obelisks) add(obelisk.y, () => {
        this.stand(`obelisk-${obelisk.form}${obelisk.isLit ? '-lit' : ''}`, obelisk.x, obelisk.y + 8, 0.95)
      })
      add(swarm.shrine.y, () => {
        const isWon = swarm.phase === 'won', left = swarm.obelisks.length - swarm.litObelisks
        this.stand(isWon ? 'shrinebroken' : 'shrine', 0, swarm.shrine.y, 1.1)
        if (!isWon && left > 0) this.stand('shield', 0, swarm.shrine.y, 1.1 + Math.sin(this.time * 2) * 0.012, 0.35 + left * 0.21)
        if (!isWon && left === 0) this.bar(0, swarm.shrine.y, 210, 150, swarm.shrine.hp / swarm.shrine.maxHp, LIME)
      })
    }
    const name = `spirit-${this.skin}-${swarm.form || 'none'}`
    for (const spirit of swarm.spirits) add(spirit.y, () => {
      const lift = 4 + Math.sin(this.time * 5 + spirit.id * 2.1) * 3
      this.stand(name, spirit.x, spirit.y, 1, swarm.calm > 0 && Math.sin(this.time * 24) > 0.3 ? 0.4 : 1, lift, 1, this.density * 1.2)
      if (spirit.armor > 0) this.stand('armor' + Math.min(2, spirit.armor), spirit.x, spirit.y, 1, 0.9, 13 + lift)
    })
    items.sort((a, b) => b[0] - a[0])
    for (const item of items) item[1]()
  }

  bar(x, y, up, width, share, color) {
    const at = this.camera.see(x, y), g = this.g, wide = width * at.scale, top = at.y - up * at.scale
    g.globalAlpha = 1
    g.fillStyle = '#0b1220d0'
    g.fillRect(at.x - wide / 2 - 2, top - 2, wide + 4, 9)
    g.fillStyle = color
    g.fillRect(at.x - wide / 2, top, wide * clamp(share, 0, 1), 5)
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
    if (this.linkGlow > 0) {
      const image = tint('thread', TINT[swarm.form || 'none'], 2), spirits = swarm.spirits
      // Neighbours in the golden spiral are 5, 8 and 13 places apart.
      for (let i = 0; i < spirits.length; i++) for (const step of [5, 8]) {
        const other = spirits[i + step]
        if (!other) continue
        const from = camera.see(spirits[i].x, spirits[i].y), to = camera.see(other.x, other.y)
        from.y -= 13 * from.scale; to.y -= 13 * to.scale
        this.between(image, from, to, 7 * from.scale, this.linkGlow * (0.45 + 0.4 * Math.sin(this.time * 20 + i)))
      }
    }
    for (const soul of swarm.souls) if (this.isNear(soul.y)) {
      const at = camera.see(soul.x, soul.y), size = 26 * at.scale
      g.globalAlpha = Math.min(1, CONFIG.soul.life - soul.age)
      g.drawImage(tint('soul', '#fff3b8', 2), at.x - size / 2, at.y - size * (0.9 + 0.15 * Math.sin(this.time * 6 + soul.id)), size, size)
    }
    for (const flash of this.flashes) {
      flash.age += dt
      const share = Math.min(1, flash.age / flash.seconds), at = camera.see(flash.x, flash.y)
      if (flash.kind === 'slash' || flash.kind === 'bolt') {
        const to = camera.see(flash.toX, flash.toY)
        at.y -= 12 * at.scale; to.y -= 14 * to.scale
        this.between(tint(flash.kind === 'bolt' ? 'thread' : 'slash', flash.color, 2), at, to, (flash.kind === 'bolt' ? 9 : 5) * at.scale, 1 - share)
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
    for (const word of this.words) {
      word.age += dt
      const at = camera.see(word.x, word.y)
      g.globalAlpha = clamp(2.4 - word.age * 2, 0, 1)
      g.font = `700 ${word.size * at.scale}px ui-serif, "New York", Georgia, serif`
      g.textAlign = 'center'
      g.lineWidth = 5 * at.scale
      g.strokeStyle = '#0b1220'
      g.lineJoin = 'round'
      g.strokeText(word.text, at.x, at.y - (30 + word.age * 50) * at.scale)
      g.fillStyle = word.color
      g.fillText(word.text, at.x, at.y - (30 + word.age * 50) * at.scale)
    }
    this.words = this.words.filter(word => word.age < 1.2)
  }
}
