// Every picture of the game, drawn by code. Tools/export-art.js saves the same pictures for the iPhone version.
// Each entry: width, height, where its feet are (0 top, 1 bottom), and how to draw it. The origin is the middle.
const TINT = { none: '#f4efd9', air: '#6fe4ff', fire: '#ff6250', earth: '#ffbb3d', lightning: '#b592ff' }
const DEEP = { none: '#a99f86', air: '#1f8fbd', fire: '#b3202a', earth: '#b8701a', lightning: '#6340c9' }
const PALE = { none: '#ffffff', air: '#e6fbff', fire: '#ffe0c9', earth: '#fff0c4', lightning: '#f0e8ff' }
const LIME = '#c3f53f', NIGHT = '#1b1226', BARK = '#33243f', BARKLIGHT = '#574067'
const SKINS = ['wisp', 'leaf', 'lantern', 'fox', 'moon'], AURAS = ['mist', 'petal', 'rune', 'star']

function shape(g, fill, stroke, width, path) {
  g.beginPath()
  path(g)
  if (fill) { g.fillStyle = fill; g.fill() }
  if (stroke) { g.strokeStyle = stroke; g.lineWidth = width; g.lineJoin = g.lineCap = 'round'; g.stroke() }
}
const oval = (x, y, rx, ry, turn = 0) => g => g.ellipse(x, y, rx, ry, turn, 0, Math.PI * 2)
const poly = (...points) => g => { points.forEach((p, i) => i ? g.lineTo(p[0], p[1]) : g.moveTo(p[0], p[1])); g.closePath() }
const line = (...points) => g => points.forEach((p, i) => i ? g.lineTo(p[0], p[1]) : g.moveTo(p[0], p[1]))
function halo(g, x, y, radius, color, strength) {
  const light = g.createRadialGradient(x, y, 0, x, y, radius)
  light.addColorStop(0, color + strength)
  light.addColorStop(1, color + '00')
  g.fillStyle = light
  g.fillRect(x - radius, y - radius, radius * 2, radius * 2)
}
function noise(seed) {
  let a = seed
  return () => { a = (a * 16807 + 11) % 2147483647; return a / 2147483647 }
}

function drawSpirit(g, skin, form) {
  const main = TINT[form], deep = DEEP[form], pale = PALE[form]
  halo(g, 0, 2, 24, main, '88')
  const body = g.createLinearGradient(0, -14, 0, 15)
  body.addColorStop(0, pale); body.addColorStop(0.55, main); body.addColorStop(1, deep)
  let eyeY = 1
  if (skin === 'wisp') {
    shape(g, body, null, 0, q => { q.moveTo(2, -18); q.bezierCurveTo(4, -10, 12, -6, 11, 4); q.bezierCurveTo(10, 13, -10, 13, -11, 4); q.bezierCurveTo(-12, -5, -3, -8, 2, -18) })
  } else if (skin === 'leaf') {
    shape(g, body, null, 0, oval(0, 3, 11, 10))
    shape(g, deep, null, 0, q => { q.moveTo(0, -6); q.quadraticCurveTo(-13, -9, -13, -18); q.quadraticCurveTo(-2, -17, 0, -6) })
    shape(g, pale, null, 0, q => { q.moveTo(0, -6); q.quadraticCurveTo(12, -8, 14, -16); q.quadraticCurveTo(3, -17, 0, -6) })
  } else if (skin === 'lantern') {
    shape(g, body, null, 0, q => q.roundRect(-10, -9, 20, 20, 7))
    shape(g, null, deep, 1.6, line([-9, -3], [9, -3]))
    shape(g, null, deep, 1.6, line([-9, 7], [9, 7]))
    shape(g, deep, null, 0, q => q.roundRect(-6, -13, 12, 5, 2))
    shape(g, null, pale, 1.6, q => q.arc(0, -14, 4, Math.PI, 0))
    shape(g, deep, null, 0, q => q.roundRect(-5, 10, 10, 3, 1.5))
    eyeY = 2
  } else if (skin === 'fox') {
    shape(g, main, null, 0, q => { q.moveTo(5, 9); q.quadraticCurveTo(21, 10, 17, -8); q.quadraticCurveTo(12, 2, 3, 3) })
    shape(g, pale, null, 0, oval(16.5, -5, 2.6, 4, 0.2))
    shape(g, body, null, 0, q => { q.moveTo(-11, -16); q.lineTo(-3, -8); q.lineTo(3, -8); q.lineTo(11, -16); q.quadraticCurveTo(13, 2, 0, 13); q.quadraticCurveTo(-13, 2, -11, -16) })
    shape(g, pale, null, 0, poly([-5, 6], [5, 6], [0, 13]))
    eyeY = 0
  } else {
    shape(g, body, null, 0, oval(0, 4, 10, 9.5))
    shape(g, pale, null, 0, q => { q.arc(0, -11, 8, 0.15, Math.PI - 0.15); q.quadraticCurveTo(0, -5, 7.9, -10) })
    shape(g, pale, null, 0, oval(0, -14, 1.8, 1.8))
    eyeY = 3
  }
  shape(g, NIGHT, null, 0, oval(-3.9, eyeY, 1.9, 2.7))
  shape(g, NIGHT, null, 0, oval(3.9, eyeY, 1.9, 2.7))
  shape(g, '#ffffff', null, 0, oval(-3.3, eyeY - 1, 0.7, 0.9))
  shape(g, '#ffffff', null, 0, oval(4.5, eyeY - 1, 0.7, 0.9))
}

function drawImp(g) {
  shape(g, NIGHT, null, 0, poly([-15, 12], [-13, 0], [-18, -8], [-9, -8], [-8, -19], [0, -11], [8, -19], [9, -8], [18, -8], [13, 0], [15, 12], [8, 8], [4, 14], [0, 9], [-4, 14], [-8, 8]))
  shape(g, BARK, null, 0, oval(0, -1, 9, 8))
  shape(g, null, BARKLIGHT, 1.4, q => q.arc(0, -1, 9, Math.PI * 1.1, Math.PI * 1.7))
  shape(g, LIME, null, 0, poly([-7, -5], [-1, -1], [-6, 1]))
  shape(g, LIME, null, 0, poly([7, -5], [1, -1], [6, 1]))
  shape(g, null, LIME, 1.3, line([-4, 5], [-2, 3.5], [0, 5], [2, 3.5], [4, 5]))
}

function drawBrute(g) {
  shape(g, NIGHT, null, 0, poly([-40, 44], [-44, 10], [-52, 0], [-48, -22], [-30, -30], [-34, -54], [-18, -40], [18, -40], [34, -54], [30, -30], [48, -22], [52, 0], [44, 10], [40, 44], [16, 44], [12, 30], [-12, 30], [-16, 44]))
  shape(g, BARK, null, 0, poly([-36, 14], [-40, -16], [-22, -30], [22, -30], [40, -16], [36, 14], [18, 26], [-18, 26]))
  shape(g, BARKLIGHT, null, 0, poly([-40, -16], [-22, -30], [-6, -30], [-20, -16], [-24, 0], [-37, 6]))
  shape(g, '#45324f', null, 0, poly([22, -30], [40, -16], [37, 6], [26, 0], [24, -14]))
  shape(g, NIGHT, null, 0, poly([-17, -34], [17, -34], [15, -12], [0, -4], [-15, -12]))
  shape(g, LIME, null, 0, poly([-12, -25], [-3, -20], [-11, -17]))
  shape(g, LIME, null, 0, poly([12, -25], [3, -20], [11, -17]))
  shape(g, null, LIME, 2.4, line([0, 2], [-5, 9], [3, 13], [-2, 22]))
  shape(g, null, LIME, 1.6, line([3, 13], [12, 11], [16, 17]))
  shape(g, null, LIME, 1.6, line([-28, -10], [-31, 0], [-26, 6]))
}

function drawHexer(g) {
  halo(g, 0, 2, 26, LIME, '55')
  shape(g, NIGHT, null, 0, q => { q.moveTo(0, -31); q.quadraticCurveTo(19, -16, 17, 12); q.lineTo(21, 28); q.lineTo(11, 23); q.lineTo(5, 31); q.lineTo(0, 23); q.lineTo(-5, 31); q.lineTo(-11, 23); q.lineTo(-21, 28); q.lineTo(-17, 12); q.quadraticCurveTo(-19, -16, 0, -31) })
  shape(g, BARKLIGHT, null, 0, q => { q.moveTo(0, -27); q.quadraticCurveTo(-15, -14, -14, 8); q.quadraticCurveTo(-8, -14, 0, -27) })
  shape(g, '#0e0815', null, 0, oval(0, -9, 8.5, 9))
  shape(g, LIME, null, 0, oval(-3.2, -9, 1.7, 2.6))
  shape(g, LIME, null, 0, oval(3.2, -9, 1.7, 2.6))
  shape(g, LIME, null, 0, oval(0, 10, 5.5, 5.5))
  shape(g, '#f4ffd0', null, 0, oval(-1.4, 8.6, 2.2, 2.2))
}

/// `state` 0 is whole, 1 is cracked, 2 is about to fall, 3 has fallen.
function drawWall(g, state) {
  const random = noise(9)
  if (state < 3) shape(g, '#0a0612aa', null, 0, oval(0, 33, 158, 9))
  for (let i = 0; i < 13; i++) {
    const x = -150 + i * 25, top = -36 - random() * 20, lean = (random() - 0.5) * 12 * (1 + state)
    const isShort = state === 3 || state === 2 && i % 3 === 1 || state === 1 && i % 6 === 4
    if (state === 3 && i % 3 === 1) continue
    const height = isShort ? top * 0.3 + 6 : top
    shape(g, NIGHT, null, 0, poly([x - 15, 32], [x - 13 + lean, height + 12], [x + lean, height - 7], [x + 13 + lean, height + 12], [x + 15, 32]))
    shape(g, i % 2 ? '#4a3258' : '#59406a', null, 0, isShort
      ? poly([x - 11, 30], [x - 9 + lean, height + 10], [x - 4 + lean, height + 3], [x + lean, height + 12], [x + 5 + lean, height + 4], [x + 6, 30])
      : poly([x - 11, 30], [x - 9 + lean, height + 14], [x + lean, height + 1], [x + 5 + lean, height + 14], [x + 4, 30]))
    shape(g, null, '#8a6a9c', 1.6, line([x - 6 + lean, height + 16], [x - 7, 24]))
    for (const y of [2, 22]) shape(g, null, NIGHT, 1, line([x - 3, y], [x + 1, y + 7]))
  }
  for (const y of [-12, 14]) {
    if (state === 3 && y < 0) continue
    // A strained beam sags, and the last one has a gap.
    const parts = state === 2 && y < 0 ? [[-156, -30], [24, 156]] : [[-156, 156]]
    for (const [from, to] of parts) for (const [color, wide, up] of [[NIGHT, 12, 0], ['#7d5a62', 6.5, 1], ['#b08a86', 1.6, 3]]) {
      shape(g, null, color, wide, q => { q.moveTo(from, y - up); q.bezierCurveTo(from + (to - from) * 0.3, y - 14 - up + state * 7, from + (to - from) * 0.7, y + 12 - up + state * 4, to, y - 4 - up + (parts.length > 1 ? 9 : 0)) })
    }
  }
  if (state === 3) return
  for (let i = 0; i < 9; i++) {
    const x = -132 + i * 33 + random() * 10, y = -4 + random() * 14
    if (state === 2 && i % 2) continue
    halo(g, x, y, 11, LIME, '66')
    shape(g, LIME, null, 0, poly([x, y - 8], [x + 4, y], [x, y + 7], [x - 4, y]))
  }
  const cracks = [[], [[-96, -22], [30, -18], [104, -8]], [[-118, -16], [-66, -20], [-8, -4], [44, -20], [92, -22], [128, -6]]][state]
  for (const [x, y] of cracks) {
    const path = line([x, y - 10], [x + 7, y], [x - 3, y + 9], [x + 6, y + 19], [x + 1, y + 32])
    shape(g, null, '#100818', 6, path)
    shape(g, null, state === 2 ? '#ffb27a' : '#ffe6c4', 2.2, path)
    shape(g, null, state === 2 ? '#ffb27a' : '#ffe6c4', 1.5, line([x - 3, y + 9], [x - 13, y + 14], [x - 16, y + 22]))
    shape(g, null, state === 2 ? '#ffb27a' : '#ffe6c4', 1.5, line([x + 7, y], [x + 16, y - 5]))
  }
}

function drawCord(g, isCut) {
  const parts = isCut ? [[-160, -60], [70, 160]] : [[-160, 160]]
  for (const [from, to] of parts) {
    const middle = (from + to) / 2, wave = isCut ? 10 : 6
    const path = q => { q.moveTo(from, 0); q.bezierCurveTo(middle - 40, -wave, middle + 20, wave, to, isCut ? 6 : 0) }
    shape(g, null, NIGHT, 11, path)
    shape(g, null, '#5d3b5e', 6.5, path)
    shape(g, null, '#8a5f86', 1.8, q => { q.moveTo(from, -2); q.bezierCurveTo(middle - 40, -wave - 2, middle + 20, wave - 2, to, isCut ? 4 : -2) })
    for (let x = from + 12; x < to; x += 22) {
      const up = Math.round(x / 22) % 2 ? -1 : 1
      shape(g, LIME, null, 0, poly([x - 4, up * 3], [x + 4, up * 3], [x + 1, up * 13]))
    }
  }
}

function drawEmblem(g, form, size, color) {
  g.save()
  g.scale(size / 20, size / 20)
  if (form === 'air') {
    for (const [y, w] of [[-9, 11], [0, 15], [9, 8]]) shape(g, null, color, 3.6, q => { q.moveTo(-15, y); q.lineTo(w - 7, y); q.arc(w - 7, y - 4.5, 4.5, Math.PI / 2, -Math.PI * 0.9, true) })
  } else if (form === 'fire') {
    shape(g, color, null, 0, q => { q.moveTo(2, -19); q.bezierCurveTo(4, -9, 15, -5, 12, 7); q.bezierCurveTo(9, 20, -10, 20, -12, 7); q.bezierCurveTo(-13, 0, -8, -4, -7, -10); q.bezierCurveTo(-3, -8, -2, -5, -2, -3); q.bezierCurveTo(2, -8, 2, -12, 2, -19) })
  } else if (form === 'earth') {
    shape(g, color, null, 0, poly([0, -17], [15, -9], [15, 8], [0, 17], [-15, 8], [-15, -9]))
    shape(g, null, 'rgba(0,0,0,.45)', 2.6, line([-14, -8], [0, 0], [14, -8]))
    shape(g, null, 'rgba(0,0,0,.45)', 2.6, line([0, 0], [0, 16]))
  } else {
    shape(g, color, null, 0, poly([4, -19], [-11, 3], [-2, 3], [-5, 19], [12, -5], [2, -5]))
  }
  g.restore()
}

/// A curtain of light that fades out before its edges.
function drawVeil(g, main, pale) {
  const veil = g.createRadialGradient(0, 22, 4, 0, 12, 66)
  veil.addColorStop(0, pale + '90'); veil.addColorStop(0.35, main + '78'); veil.addColorStop(0.8, main + '30'); veil.addColorStop(1, main + '00')
  g.fillStyle = veil
  g.beginPath(); g.moveTo(-50, 62); g.lineTo(-50, -14); g.quadraticCurveTo(0, -42, 50, -14); g.lineTo(50, 62); g.fill()
  shape(g, null, main + 'cc', 5, line([-50, 62], [50, 62]))
  shape(g, null, pale, 1.6, line([-50, 62], [50, 62]))
}
/// A pillar with a dark rim, a light side and a glowing line inside.
function drawPillar(g, x, top, wide, dark, light, glow) {
  shape(g, NIGHT, null, 0, poly([x - wide - 4, 66], [x - wide, top - 2], [x + wide, top - 2], [x + wide + 4, 66]))
  shape(g, dark, null, 0, poly([x - wide - 1, 63], [x - wide + 3, top], [x + wide - 3, top], [x + wide + 1, 63]))
  shape(g, light, null, 0, poly([x - wide - 1, 63], [x - wide + 3, top], [x - wide * 0.1, top], [x - wide * 0.1, 63]))
  shape(g, null, glow, 1.8, line([x + wide * 0.35, top + 12], [x + wide * 0.4, 52]))
  shape(g, NIGHT, null, 0, q => q.roundRect(x - wide - 7, 56, wide * 2 + 14, 13, 3))
  shape(g, '#6d6b8a', null, 0, q => q.roundRect(x - wide - 4, 58, wide * 2 + 8, 5, 2))
}

/// Each element has a torii of its own shape, so its outline alone tells which one it is.
function drawGate(g, form) {
  const main = TINT[form], pale = PALE[form]
  halo(g, 0, 10, 78, main, '4c')
  drawVeil(g, main, pale)
  if (form === 'air') {
    // Slender, with a wide roof like open wings and ribbons in the wind.
    for (const side of [-1, 1]) drawPillar(g, side * 57, -44, 5.5, '#7fa9bd', '#dff4fa', main)
    for (const [color, grow] of [[NIGHT, 4], ['#e9fbff', 0]]) shape(g, color, null, 0, q => {
      q.moveTo(-84 - grow, -76 - grow); q.quadraticCurveTo(-46, -46 - grow, 0, -50 - grow); q.quadraticCurveTo(46, -46 - grow, 84 + grow, -76 - grow)
      q.quadraticCurveTo(58, -38 + grow, 0, -38 + grow); q.quadraticCurveTo(-58, -38 + grow, -84 - grow, -76 - grow)
    })
    shape(g, null, main, 3, q => { q.moveTo(-70, -60); q.quadraticCurveTo(-36, -44, 0, -44); q.quadraticCurveTo(36, -44, 70, -60) })
    for (const side of [-1, 1]) for (const [low, wide] of [[-30, 17], [-16, 12]]) {
      shape(g, null, pale + 'e0', 3, q => { q.moveTo(side * 60, low); q.bezierCurveTo(side * 74, low - 8, side * 68, low + 14, side * (62 + wide), low + 6) })
    }
    for (const [y, wide] of [[4, 34], [24, 40], [44, 30]]) shape(g, null, pale + 'a0', 2, q => { q.moveTo(-wide, y); q.quadraticCurveTo(0, y - 13, wide, y); q.quadraticCurveTo(wide + 6, y - 8, wide - 3, y - 9) })
  } else if (form === 'fire') {
    // A classic red torii, but its beam burns.
    for (const side of [-1, 1]) drawPillar(g, side * 57, -40, 8, '#7e1c2b', '#d8383f', '#ffcf7a')
    for (let i = 0; i < 9; i++) {
      const x = -64 + i * 16, high = [15, 24, 18, 30, 36, 28, 20, 26, 14][i]
      for (const [color, part] of [['#d8322f', 1], ['#ff8a3d', 0.7], ['#ffe39a', 0.38]]) {
        shape(g, color, null, 0, q => { q.moveTo(x - 9 * part, -50); q.quadraticCurveTo(x - 8 * part, -50 - high * part * 0.6, x + 3, -52 - high * part); q.quadraticCurveTo(x + 10 * part, -50 - high * part * 0.4, x + 8 * part, -50) })
      }
    }
    shape(g, NIGHT, null, 0, poly([-80, -62], [-72, -40], [72, -40], [80, -62], [0, -55]))
    shape(g, '#c42f39', null, 0, poly([-75, -58], [-69, -44], [69, -44], [75, -58], [0, -52]))
    shape(g, null, '#ff9d6b', 1.8, line([-72, -57], [0, -51], [72, -57]))
    shape(g, NIGHT, null, 0, q => q.roundRect(-66, -32, 132, 11, 2))
    shape(g, '#a32534', null, 0, q => q.roundRect(-63, -30, 126, 6, 2))
  } else if (form === 'earth') {
    // Heavy blocks with a rope, broader than any other gate.
    for (const side of [-1, 1]) {
      for (const [y, wide, tone] of [[42, 21, '#8a6a45'], [15, 18, '#a27c4d'], [-12, 19, '#8f6d47'], [-36, 17, '#a9834f']]) {
        const x = side * 57
        shape(g, NIGHT, null, 0, poly([x - wide, y + 24], [x - wide + 2, y - 3], [x - wide + 8, y - 6], [x + wide - 5, y - 5], [x + wide, y + 24]))
        shape(g, tone, null, 0, poly([x - wide + 4, y + 20], [x - wide + 5, y], [x - wide + 10, y - 2], [x + wide - 8, y - 1], [x + wide - 4, y + 20]))
        shape(g, null, '#e7c583', 2, line([x - wide + 7, y + 1], [x + wide - 9, y + 1]))
        shape(g, null, '#4d3825', 1.5, line([x + 3, y + 3], [x + 6, y + 10], [x + 1, y + 17]))
      }
    }
    shape(g, NIGHT, null, 0, poly([-86, -38], [-82, -68], [-60, -76], [60, -74], [84, -66], [86, -38]))
    shape(g, '#a07b4c', null, 0, poly([-81, -43], [-78, -65], [-58, -71], [58, -69], [79, -63], [81, -43]))
    shape(g, '#c79f61', null, 0, poly([-78, -65], [-58, -71], [58, -69], [79, -63], [56, -60], [-56, -61]))
    shape(g, '#5f9a5d', null, 0, q => { q.moveTo(-76, -66); q.quadraticCurveTo(-50, -78, -28, -70); q.quadraticCurveTo(-36, -60, -50, -63); q.quadraticCurveTo(-62, -56, -76, -66) })
    for (const [wide, color] of [[8, NIGHT], [5, '#f1dfae']]) shape(g, null, color, wide, q => { q.moveTo(-42, -34); q.quadraticCurveTo(0, -20, 42, -34) })
    for (const x of [-26, 26]) shape(g, '#fff8e2', null, 0, poly([x - 4, -28], [x + 4, -28], [x + 1, -20], [x + 7, -20], [x + 1, -9], [x + 1, -17], [x - 4, -17]))
  } else {
    // Dark split pillars, a beam in two halves and a bolt that jumps the gap.
    for (const side of [-1, 1]) {
      const x = side * 57
      shape(g, NIGHT, null, 0, poly([x - 14, 66], [x - 8, 14], [x - 13, 10], [x - 5, -84], [x + 5, -84], [x + 11, 4], [x + 6, 8], [x + 14, 66]))
      shape(g, '#4b3786', null, 0, poly([x - 10, 63], [x - 4, 12], [x - 8, 8], [x - 1, -76], [x + 3, -76], [x + 7, 2], [x + 2, 6], [x + 10, 63]))
      shape(g, '#7d62cf', null, 0, poly([x - 10, 63], [x - 4, 12], [x - 8, 8], [x - 1, -76], [x, 4], [x - 2, 63]))
      shape(g, null, pale, 2, line([x + 1, -66], [x - 3, -40], [x + 4, -28], [x - 2, 0], [x + 3, 22], [x - 2, 52]))
      halo(g, x, -84, 20, main, 'ee')
      shape(g, pale, null, 0, poly([x, -94], [x + 5, -84], [x, -74], [x - 5, -84]))
      shape(g, NIGHT, null, 0, poly([side * 82, -66], [side * 76, -40], [side * 26, -34], [side * 32, -46], [side * 22, -52]))
      shape(g, '#6a50b8', null, 0, poly([side * 77, -61], [side * 72, -44], [side * 34, -39], [side * 38, -47], [side * 31, -52]))
    }
    for (const [wide, color] of [[8, main + '88'], [3, '#ffffff']]) shape(g, null, color, wide, line([-28, -45], [-14, -54], [-6, -38], [6, -52], [14, -40], [28, -45]))
  }
  halo(g, 0, 14, 40, main, '99')
  shape(g, 'rgba(12,9,28,.82)', main, 3.5, oval(0, 14, 25, 25))
  shape(g, null, pale + '99', 1.2, oval(0, 14, 20.5, 20.5))
  g.save(); g.translate(0, 14); drawEmblem(g, form, 16, pale); g.restore()
}

function drawObelisk(g, form, isLit) {
  const main = TINT[form]
  if (isLit) halo(g, 0, -20, 60, main, 'aa')
  shape(g, '#111827', null, 0, poly([-26, 52], [-20, 40], [-17, -40], [0, -60], [17, -40], [20, 40], [26, 52]))
  shape(g, isLit ? '#8fa4b3' : '#5a7080', null, 0, poly([-16, 40], [-13, -38], [0, -54], [0, 40]))
  shape(g, isLit ? '#64798a' : '#3d5060', null, 0, poly([16, 40], [13, -38], [0, -54], [0, 40]))
  shape(g, '#46596a', null, 0, poly([-23, 50], [-18, 41], [18, 41], [23, 50]))
  g.save()
  g.translate(0, -10)
  drawEmblem(g, form, 11, isLit ? PALE[form] : main)
  g.restore()
  for (const y of [14, 25]) shape(g, null, main + (isLit ? 'ff' : '88'), 2.2, line([-6, y], [0, y + 5], [6, y]))
}

function drawShrine(g, isBroken) {
  if (!isBroken) halo(g, 0, -20, 118, LIME, '55')
  const stone = '#4c3b5b', light = '#6e5880'
  shape(g, NIGHT, null, 0, poly([-104, 84], [-92, 56], [92, 56], [104, 84]))
  shape(g, stone, null, 0, poly([-97, 80], [-88, 60], [88, 60], [97, 80]))
  for (const side of [-1, 1]) {
    const top = isBroken && side > 0 ? 4 : -58
    shape(g, NIGHT, null, 0, poly([side * 82, 62], [side * 78, top], [side * 48, top + (isBroken ? 12 : 0)], [side * 46, 62]))
    shape(g, side < 0 ? light : stone, null, 0, poly([side * 77, 58], [side * 73, top + 6], [side * 53, top + (isBroken ? 16 : 6)], [side * 51, 58]))
    for (const y of [18, 38]) shape(g, null, NIGHT, 2, line([side * 76, y], [side * 52, y + 2]))
  }
  if (!isBroken) {
    shape(g, NIGHT, null, 0, poly([-106, -54], [-88, -82], [-40, -72], [0, -96], [40, -72], [88, -82], [106, -54], [84, -46], [-84, -46]))
    shape(g, light, null, 0, poly([-96, -57], [-84, -74], [-39, -64], [0, -86], [0, -53], [-82, -51]))
    shape(g, stone, null, 0, poly([96, -57], [84, -74], [39, -64], [0, -86], [0, -53], [82, -51]))
    shape(g, '#0d0714', null, 0, q => { q.moveTo(-42, 60); q.lineTo(-42, -10); q.quadraticCurveTo(0, -54, 42, -10); q.lineTo(42, 60) })
    halo(g, 0, 8, 46, LIME, 'cc')
    shape(g, NIGHT, LIME, 3, oval(0, 8, 21, 27))
    shape(g, LIME, null, 0, oval(0, 8, 7, 21))
    shape(g, '#f8ffe0', null, 0, oval(0, 4, 2.4, 9))
  } else {
    shape(g, stone, null, 0, poly([-30, 60], [-22, 34], [4, 28], [22, 44], [34, 60]))
    shape(g, light, null, 0, poly([-22, 34], [4, 28], [-4, 48], [-26, 56]))
    halo(g, 0, 20, 50, '#ffffff', '66')
  }
}

function drawShield(g) {
  const dome = g.createRadialGradient(0, 10, 60, 0, 0, 128)
  dome.addColorStop(0, LIME + '00'); dome.addColorStop(0.8, LIME + '3a'); dome.addColorStop(0.97, LIME + 'c8'); dome.addColorStop(1, LIME + '00')
  g.fillStyle = dome
  g.beginPath(); g.arc(0, 0, 128, 0, Math.PI * 2); g.fill()
  for (let i = 0; i < 6; i++) {
    const turn = i * Math.PI / 3
    shape(g, null, LIME + '50', 1.6, line([Math.cos(turn) * 36, Math.sin(turn) * 36], [Math.cos(turn) * 120, Math.sin(turn) * 120]))
    shape(g, null, LIME + '50', 1.6, line([Math.cos(turn) * 78, Math.sin(turn) * 78], [Math.cos(turn + Math.PI / 3) * 78, Math.sin(turn + Math.PI / 3) * 78]))
  }
}

// MARK: The bridge

/// Four rows of worn slabs, one above the other. The view cuts the picture into strips that follow the path.
function drawBridge(g) {
  const random = noise(77), tones = ['#5d5f80', '#666789', '#56597a', '#6d6c8c', '#605a7c']
  g.fillStyle = '#20203a'
  g.fillRect(-170, -128, 340, 256)
  for (let row = 0; row < 8; row++) {
    const y = -128 + row * 32, isWide = row % 2 === 0
    let x = -160 - (isWide ? 0 : 24)
    while (x < 156) {
      // The middle is one line of long, polished stones that many feet have crossed.
      const isMiddle = x > -30 && x < 10
      const width = isMiddle ? 34 - x : Math.min(x < -30 ? -30 - x : 200, 40 + random() * 28)
      const next = x + Math.max(16, width), left = Math.max(-160, x), wide = Math.min(160, next) - left
      if (wide > 5) {
        const tone = isMiddle ? ['#7b7996', '#74738f'][row % 2] : tones[Math.floor(random() * tones.length)]
        shape(g, '#17172c', null, 0, q => q.roundRect(left + 1, y + 1, wide - 1, 31, 4))
        shape(g, tone, null, 0, q => q.roundRect(left + 2, y + 1.5, wide - 4, 26.5, 4))
        shape(g, 'rgba(225,215,255,.16)', null, 0, q => q.roundRect(left + 4, y + 2.5, wide - 8, 3, 2))
        shape(g, 'rgba(12,10,32,.24)', null, 0, q => q.roundRect(left + 3, y + 21, wide - 6, 7, 3))
        for (let i = 0; i < 7; i++) shape(g, random() < 0.5 ? 'rgba(20,18,44,.22)' : 'rgba(235,228,255,.13)', null, 0, oval(left + 5 + random() * (wide - 10), y + 5 + random() * 19, 0.8 + random() * 1.8, 0.7 + random()))
        // Chipped corners, cracks and a little moss.
        if (random() < 0.4) shape(g, '#1c1c34', null, 0, random() < 0.5 ? poly([left + 1, y + 1], [left + 9, y + 1], [left + 1, y + 7]) : poly([left + wide - 1, y + 29], [left + wide - 9, y + 29], [left + wide - 1, y + 22]))
        if (random() < 0.28) { const c = left + wide * (0.3 + random() * 0.4); shape(g, null, 'rgba(18,16,38,.7)', 1.2, line([c, y + 2], [c + 4, y + 9], [c - 1, y + 16], [c + 5, y + 27])) }
        if (!isMiddle && random() < 0.2) for (let i = 0; i < 3; i++) shape(g, '#4f7c6d', null, 0, oval(left + 7 + random() * 12, y + 23 + random() * 4, 3 + random() * 4, 1.8))
      }
      x = next
    }
  }
  // Darker towards the railings, so the lane looks slightly arched.
  const shade = g.createLinearGradient(-170, 0, 170, 0)
  for (const [stop, dark] of [[0, 'c0'], [0.13, '58'], [0.34, '08'], [0.66, '08'], [0.87, '58'], [1, 'c0']]) shade.addColorStop(stop, '#0f0d28' + dark)
  g.fillStyle = shade
  g.fillRect(-170, -128, 340, 256)
  for (const side of [-1, 1]) {
    g.fillStyle = '#2a1428'; g.fillRect(side < 0 ? -170 : 158, -128, 12, 256)
    g.fillStyle = '#7a2f42'; g.fillRect(side < 0 ? -168 : 160, -128, 8, 256)
    g.fillStyle = '#a8485a'; g.fillRect(side < 0 ? -162 : 160, -128, 2, 256)
  }
}

function drawPost(g) {
  shape(g, NIGHT, null, 0, q => q.roundRect(-8, -22, 16, 50, 2))
  shape(g, '#74283b', null, 0, q => q.roundRect(-6, -20, 12, 47, 1))
  shape(g, '#b5495a', null, 0, q => q.roundRect(-6, -20, 5, 47, 1))
  shape(g, NIGHT, null, 0, q => { q.moveTo(-9, -20); q.lineTo(9, -20); q.quadraticCurveTo(9, -27, 0, -31); q.quadraticCurveTo(-9, -27, -9, -20) })
  shape(g, '#d9a94e', null, 0, q => { q.moveTo(-6, -21); q.lineTo(6, -21); q.quadraticCurveTo(6, -26, 0, -28); q.quadraticCurveTo(-6, -26, -6, -21) })
  shape(g, '#d9a94e', null, 0, q => q.roundRect(-6, 8, 12, 3, 1))
}

function drawLantern(g) {
  halo(g, 0, 0, 34, '#ffb45e', '70')
  shape(g, NIGHT, null, 0, q => q.roundRect(-13, -19, 26, 38, 10))
  const paper = g.createLinearGradient(0, -16, 0, 16)
  paper.addColorStop(0, '#ff9d4d'); paper.addColorStop(0.5, '#ffedb0'); paper.addColorStop(1, '#ff8a45')
  shape(g, paper, null, 0, q => q.roundRect(-11, -15, 22, 30, 9))
  for (const y of [-9, -3, 3, 9]) shape(g, null, 'rgba(150,60,30,.45)', 1.2, q => { q.moveTo(-10.5, y); q.quadraticCurveTo(0, y + 2, 10.5, y) })
  shape(g, '#3a1a26', null, 0, q => q.roundRect(-7, -20, 14, 5, 2))
  shape(g, '#3a1a26', null, 0, q => q.roundRect(-7, 14, 14, 5, 2))
  shape(g, '#a8323c', null, 0, poly([0, -7], [5, 0], [0, 7], [-5, 0]))
}

/// The foot of a tree sinks into the mist.
function fadeFoot(g, top, bottom) {
  const mist = g.createLinearGradient(0, top, 0, bottom)
  mist.addColorStop(0, '#00000000'); mist.addColorStop(1, '#000000ff')
  g.globalCompositeOperation = 'destination-out'
  g.fillStyle = mist
  g.fillRect(-200, top, 400, bottom - top + 60)
  g.globalCompositeOperation = 'source-over'
}

function drawPine(g) {
  shape(g, '#171634', null, 0, poly([-6, 92], [-3, -60], [3, -60], [7, 92]))
  for (const [y, wide] of [[52, 58], [22, 50], [-6, 41], [-32, 31], [-55, 20]]) {
    const layer = grow => q => { q.moveTo(0, y - 44 - grow); q.quadraticCurveTo(wide * 0.35, y - 14, wide + grow, y + 4); q.quadraticCurveTo(wide * 0.5, y + 1, wide * 0.42, y + 10); q.quadraticCurveTo(0, y + 2, -wide * 0.42, y + 10); q.quadraticCurveTo(-wide * 0.5, y + 1, -wide - grow, y + 4); q.quadraticCurveTo(-wide * 0.35, y - 14, 0, y - 44 - grow) }
    shape(g, '#1b2146', null, 0, layer(2))
    shape(g, '#2a3a63', null, 0, layer(-2))
    shape(g, null, '#5a6d9b', 2, q => { q.moveTo(-3, y - 38); q.quadraticCurveTo(-wide * 0.33, y - 12, -wide * 0.88, y + 2) })
  }
  fadeFoot(g, 30, 88)
}

function drawCherry(g) {
  const random = noise(12)
  shape(g, '#21162f', null, 0, q => { q.moveTo(-11, 92); q.quadraticCurveTo(-3, 50, -10, 12); q.lineTo(-40, -22); q.lineTo(-34, -26); q.lineTo(-3, 2); q.lineTo(4, -34); q.lineTo(10, -33); q.lineTo(8, 6); q.lineTo(36, -16); q.lineTo(40, -11); q.lineTo(12, 20); q.quadraticCurveTo(6, 50, 14, 92) })
  for (const [x, y, r, tone] of [[-42, -26, 27, 0], [40, -20, 26, 0], [0, -40, 36, 0], [-24, -50, 25, 0], [27, -50, 26, 0], [-38, -32, 21, 1], [36, -28, 20, 1], [-4, -52, 28, 1], [-20, -60, 15, 2], [14, -66, 17, 2], [-46, -40, 11, 2], [38, -38, 11, 2]]) {
    shape(g, ['#7c3f74', '#b45f93', '#e391b4'][tone], null, 0, q => { for (let i = 0; i <= 10; i++) { const turn = i / 10 * Math.PI * 2, far = r * (0.92 + 0.16 * (i % 2)); q.lineTo(x + Math.cos(turn) * far, y + Math.sin(turn) * far * 0.8) } })
  }
  for (let i = 0; i < 46; i++) { const turn = random() * 6.28, far = Math.sqrt(random()) * 44; shape(g, random() < 0.5 ? '#ffd0e0' : '#f4aecb', null, 0, oval(Math.cos(turn) * far * 1.35, -42 + Math.sin(turn) * far * 0.75, 1.6, 1.3)) }
  fadeFoot(g, 28, 88)
}

function drawCloud(g) {
  for (const [x, y, wide, high] of [[-58, 8, 62, 17], [6, -4, 84, 24], [66, 10, 58, 15], [-10, 14, 118, 15]]) {
    g.save(); g.translate(x, y); g.scale(1, high / wide); halo(g, 0, 0, wide, '#ffffff', '6a'); g.restore()
  }
}

// MARK: Far away

/// A line of mountains that fades into the mist at its foot. `layer` 0 is the farthest one.
function drawHills(g, layer) {
  const random = noise([5, 23, 41][layer]), wide = 300, floor = 90
  const color = ['#8a6c9f', '#5c4f88', '#373767'][layer], light = ['#b58aae', '#7a679f', '#4a4a80'][layer]
  if (layer < 2) {
    for (const [x, high, half] of layer ? [[-250, 88, 110], [-120, 62, 90], [120, 104, 120], [262, 70, 100]] : [[-190, 122, 150], [-20, 84, 120], [178, 138, 160]]) {
      const top = floor - high
      shape(g, color, null, 0, q => { q.moveTo(x - half, floor); q.quadraticCurveTo(x - half * 0.32, top + high * 0.42, x - 9, top + 3); q.lineTo(x + 6, top); q.quadraticCurveTo(x + half * 0.4, top + high * 0.5, x + half, floor) })
      shape(g, light, null, 0, q => { q.moveTo(x - 9, top + 3); q.lineTo(x + 6, top); q.lineTo(x + 13, top + 14); q.lineTo(x + 5, top + 11); q.lineTo(x + 1, top + 25); q.lineTo(x - 7, top + 15); q.lineTo(x - 17, top + 24) })
    }
  }
  if (layer > 0) {
    // Woods on the nearer lines, with a pagoda.
    shape(g, color, null, 0, q => {
      q.moveTo(-wide, floor)
      for (let x = -wide; x < wide; x += 9) { const y = floor - (layer === 2 ? 34 : 22) - Math.sin(x * 0.021 + layer) * 13; q.lineTo(x, y); q.lineTo(x + 4.5, y - 9 - random() * 13); q.lineTo(x + 9, y) }
      q.lineTo(wide, floor)
    })
  }
  if (layer === 1) for (let i = 0; i < 4; i++) {
    const x = -196, y = 36 - i * 17, half = 21 - i * 3.6
    shape(g, '#4a3f74', null, 0, poly([x - half, y], [x - half * 0.6, y - 8], [x + half * 0.6, y - 8], [x + half, y]))
    shape(g, '#4a3f74', null, 0, poly([x - half * 0.5, y + 11], [x - half * 0.5, y], [x + half * 0.5, y], [x + half * 0.5, y + 11]))
    shape(g, '#ffcf86', null, 0, oval(x, y + 5, 1.7, 2.2))
  }
  fadeFoot(g, [30, 48, 62][layer], floor)
}

function drawMoon(g) {
  halo(g, 0, 0, 90, '#ffe3d0', '66')
  shape(g, '#ffeed8', null, 0, oval(0, 0, 34, 34))
  for (const [x, y, r] of [[-11, -8, 7], [9, 6, 9], [13, -13, 4], [-8, 14, 5]]) shape(g, '#f0d3c4', null, 0, oval(x, y, r, r * 0.86))
}

// MARK: Light

function drawAura(g, name) {
  const ring = g.createRadialGradient(0, 0, 40, 0, 0, 98)
  ring.addColorStop(0, '#ffffff22'); ring.addColorStop(0.82, '#ffffff3a'); ring.addColorStop(0.9, '#ffffffd0'); ring.addColorStop(1, '#ffffff00')
  g.fillStyle = ring
  g.beginPath(); g.arc(0, 0, 98, 0, Math.PI * 2); g.fill()
  const count = { mist: 0, petal: 14, rune: 12, star: 9 }[name]
  for (let i = 0; i < count; i++) {
    g.save()
    g.rotate(i / count * Math.PI * 2)
    g.translate(0, -74)
    if (name === 'petal') shape(g, '#ffffffcc', null, 0, q => { q.moveTo(0, -11); q.quadraticCurveTo(10, 0, 0, 11); q.quadraticCurveTo(-10, 0, 0, -11) })
    if (name === 'rune') shape(g, null, '#ffffffdd', 2.6, i % 3 === 0 ? line([-5, 7], [0, -7], [5, 7]) : i % 3 === 1 ? line([0, -8], [0, 8], [6, 2]) : line([-5, -6], [5, -1], [-5, 6]))
    if (name === 'star') {
      shape(g, '#ffffff', null, 0, poly([0, -10], [2.4, -2.4], [10, 0], [2.4, 2.4], [0, 10], [-2.4, 2.4], [-10, 0], [-2.4, -2.4]))
      shape(g, null, '#ffffff77', 1.4, line([12, 1], [38, 12]))
    }
    g.restore()
  }
}

/// What lies around the swarm in each form: wind, flames, rocks or sparks.
function drawRim(g, form) {
  const random = noise(19), main = TINT[form], pale = PALE[form], count = { air: 7, fire: 22, earth: 15, lightning: 10 }[form]
  if (form !== 'earth') {
    const light = g.createRadialGradient(0, 0, 30, 0, 0, 98)
    light.addColorStop(0, main + '00'); light.addColorStop(0.75, main + '55'); light.addColorStop(1, main + '00')
    g.fillStyle = light; g.fillRect(-100, -100, 200, 200)
  }
  for (let i = 0; i < count; i++) {
    g.save()
    g.rotate(i / count * Math.PI * 2)
    if (form === 'air') {
      for (const [far, wide, from] of [[86, 5, 0], [74, 3, 0.25], [93, 2, 0.4]]) for (let part = 0; part < 6; part++) shape(g, null, pale + ['20', '40', '70', 'a0', 'd0', 'ff'][part], wide * (part + 2) / 7, q => q.arc(0, 0, far, from + part * 0.1, from + part * 0.1 + 0.11))
    } else if (form === 'fire') {
      const high = 14 + random() * 14
      for (const [color, part] of [['#d8322f', 1], ['#ff8a3d', 0.68], ['#ffe39a', 0.36]]) shape(g, color, null, 0, q => { q.moveTo(-11 * part, -72); q.quadraticCurveTo(-9 * part, -72 - high * part * 0.7, 5, -72 - high * part); q.quadraticCurveTo(10 * part, -74 - high * part * 0.2, 11 * part, -72) })
    } else if (form === 'earth') {
      const size = 9 + random() * 8
      shape(g, NIGHT, null, 0, poly([-size - 2, -74], [-size * 0.7, -84 - size * 0.7], [size * 0.5, -86 - size * 0.8], [size + 2, -78], [size * 0.7, -68], [-size * 0.6, -67]))
      shape(g, i % 2 ? '#a27c4d' : '#8a6a45', null, 0, poly([-size, -75], [-size * 0.6, -81 - size * 0.7], [size * 0.4, -83 - size * 0.8], [size, -78], [size * 0.5, -71], [-size * 0.5, -70]))
      shape(g, null, main, 2.4, line([-size * 0.6, -80 - size * 0.7], [size * 0.4, -82 - size * 0.8], [size, -78]))
    } else {
      const path = line([-24, -78], [-12, -88 - random() * 8], [-6, -76], [6, -90], [12, -77], [26, -84])
      shape(g, null, main + '99', 7, path)
      shape(g, null, '#ffffff', 2.2, path)
    }
    g.restore()
  }
}

function drawFlame(g) {
  halo(g, 0, 4, 20, '#ff7a3a', '77')
  for (const [color, part] of [['#e23d31', 1], ['#ff9440', 0.72], ['#ffeaa6', 0.4]]) shape(g, color, null, 0, q => { q.moveTo(2, 18 - 36 * part); q.bezierCurveTo(4, 18 - 22 * part, 12 * part, 18 - 14 * part, 9 * part, 18 - 5 * part); q.quadraticCurveTo(0, 22, -9 * part, 18 - 5 * part); q.bezierCurveTo(-13 * part, 18 - 14 * part, -3, 18 - 20 * part, 2, 18 - 36 * part) })
}
function drawArc(g, variant) {
  const random = noise(3 + variant * 8), points = [[-46, 0]]
  for (let x = -34; x < 40; x += 11) points.push([x, (random() - 0.5) * 17])
  points.push([46, 0])
  shape(g, null, '#ffffff44', 7, line(...points))
  shape(g, null, '#ffffff', 2.2, line(...points))
  shape(g, null, '#ffffffaa', 1.4, line(points[3], [points[3][0] + 9, points[3][1] + (variant ? 9 : -9)]))
}

const ART = {
  imp: [40, 38, 0.86, drawImp],
  brute: [112, 108, 0.9, drawBrute],
  hexer: [56, 70, 0.92, drawHexer],
  wall0: [330, 130, 0.75, g => drawWall(g, 0)],
  wall1: [330, 130, 0.75, g => drawWall(g, 1)],
  wall2: [330, 130, 0.75, g => drawWall(g, 2)],
  wallbroken: [330, 130, 0.75, g => drawWall(g, 3)],
  cord: [330, 36, 0.5, g => drawCord(g, false)],
  cordcut: [330, 36, 0.5, g => drawCord(g, true)],
  shrine: [240, 210, 0.86, g => drawShrine(g, false)],
  shrinebroken: [240, 210, 0.86, g => drawShrine(g, true)],
  shield: [260, 260, 0.62, drawShield],
  bridge: [340, 256, 0.5, drawBridge],
  post: [22, 62, 0.95, drawPost],
  lantern: [70, 70, 0.5, drawLantern],
  pine: [130, 190, 0.95, drawPine],
  cherry: [140, 190, 0.95, drawCherry],
  cloud: [260, 60, 0.5, drawCloud],
  hills0: [600, 180, 1, g => drawHills(g, 0)],
  hills1: [600, 180, 1, g => drawHills(g, 1)],
  hills2: [600, 180, 1, g => drawHills(g, 2)],
  moon: [180, 180, 0.5, drawMoon],
  petal: [16, 12, 0.5, g => { shape(g, '#f7a8c6', null, 0, q => { q.moveTo(-7, 0); q.quadraticCurveTo(-1, -6, 7, -2); q.lineTo(5, 0); q.lineTo(7, 2); q.quadraticCurveTo(-1, 6, -7, 0) }); shape(g, null, '#ffdbe8', 1, line([-5, 0], [3, 0])) }],
  spark: [12, 12, 0.5, g => { halo(g, 0, 0, 6, '#ffffff', 'cc'); shape(g, '#ffffff', null, 0, oval(0, 0, 1.6, 1.6)) }],
  streak: [48, 10, 0.5, g => { const l = g.createLinearGradient(-24, 0, 24, 0); l.addColorStop(0, '#ffffff'); l.addColorStop(1, '#ffffff00'); shape(g, l, null, 0, q => { q.moveTo(-24, -3.5); q.lineTo(24, 0); q.lineTo(-24, 3.5); q.arc(-20.5, 0, 3.5, Math.PI / 2, -Math.PI / 2) }) }],
  tether: [32, 16, 0.5, g => { const l = g.createLinearGradient(0, -8, 0, 8); l.addColorStop(0, '#ffffff00'); l.addColorStop(0.3, '#ffffff38'); l.addColorStop(0.46, '#ffffff'); l.addColorStop(0.54, '#ffffff'); l.addColorStop(0.7, '#ffffff38'); l.addColorStop(1, '#ffffff00'); g.fillStyle = l; g.fillRect(-16, -8, 32, 16) }],
  rope: [32, 10, 0.5, g => { g.fillStyle = '#ffffff'; g.fillRect(-16, -3.5, 32, 7) }],
  rail: [32, 10, 0.5, g => { g.fillStyle = NIGHT; g.fillRect(-16, -5, 32, 10); g.fillStyle = '#7a2b3e'; g.fillRect(-16, -3.5, 32, 7); g.fillStyle = '#c45a68'; g.fillRect(-16, -3.5, 32, 2) }],
  flame: [40, 44, 0.9, drawFlame],
  arc0: [100, 26, 0.5, g => drawArc(g, 0)],
  arc1: [100, 26, 0.5, g => drawArc(g, 1)],
  shadow: [64, 64, 0.5, g => halo(g, 0, 0, 32, '#050a12', 'b0')],
  glow: [96, 96, 0.5, g => { halo(g, 0, 0, 48, '#ffffff', 'cc') }],
  soul: [28, 28, 0.5, g => { halo(g, 0, 0, 14, '#ffffff', 'bb'); shape(g, '#ffffff', null, 0, poly([0, -7], [4, 0], [0, 7], [-4, 0])) }],
  slash: [48, 12, 0.5, g => shape(g, '#ffffff', null, 0, q => { q.moveTo(-24, 0); q.quadraticCurveTo(4, -7, 24, 0); q.quadraticCurveTo(4, 7, -24, 0) })],
  thread: [32, 10, 0.5, g => { const l = g.createLinearGradient(0, -5, 0, 5); l.addColorStop(0, '#ffffff00'); l.addColorStop(0.5, '#ffffff'); l.addColorStop(1, '#ffffff00'); g.fillStyle = l; g.fillRect(-16, -5, 32, 10) }],
  target: [120, 120, 0.5, g => { shape(g, 'rgba(195,245,63,.22)', LIME, 4, oval(0, 0, 56, 56)); shape(g, null, LIME, 2, oval(0, 0, 40, 40)); for (let i = 0; i < 4; i++) { g.save(); g.rotate(i * Math.PI / 2); shape(g, LIME, null, 0, poly([-8, -57], [8, -57], [0, -40])); g.restore() } }],
  fill: [120, 120, 0.5, g => shape(g, '#ffffff', null, 0, oval(0, 0, 56, 56))],
  armor1: [32, 32, 0.5, g => shape(g, null, '#fff0c4', 1.6, q => q.arc(0, 0, 13, Math.PI * 0.15, Math.PI * 0.85))],
  armor2: [32, 32, 0.5, g => shape(g, null, '#fff0c4', 3, q => q.arc(0, 0, 13, Math.PI * 0.15, Math.PI * 0.85))],
  circle: [140, 140, 0.5, g => { shape(g, '#ffffff22', '#ffffff', 3, oval(0, 0, 66, 66)); g.setLineDash([10, 9]); shape(g, null, '#ffffffaa', 2, oval(0, 0, 54, 54)); g.setLineDash([]) }]
}
for (const form of FORMS) {
  ART['gate-' + form] = [184, 172, 0.92, g => { g.translate(0, 10); drawGate(g, form) }]
  ART['rim-' + form] = [220, 220, 0.5, g => drawRim(g, form)]
  ART['obelisk-' + form] = [124, 126, 0.9, g => drawObelisk(g, form, false)]
  ART['obelisk-' + form + '-lit'] = [124, 126, 0.9, g => drawObelisk(g, form, true)]
  ART['emblem-' + form] = [44, 44, 0.5, g => drawEmblem(g, form, 19, TINT[form])]
}
for (const skin of SKINS) for (const form of ['none', ...FORMS]) ART[`spirit-${skin}-${form}`] = [48, 48, 0.76, g => drawSpirit(g, skin, form)]
for (const aura of AURAS) ART['aura-' + aura] = [200, 200, 0.5, g => drawAura(g, aura)]

/// White shapes that light up for a moment when something is hit.
for (const name of ['imp', 'brute', 'hexer', 'wall0', 'wall1', 'wall2']) {
  const [width, height, foot, draw] = ART[name]
  ART['white-' + name] = [width, height, foot, g => {
    draw(g)
    g.globalCompositeOperation = 'source-in'
    g.fillStyle = '#ffffff'
    g.fillRect(-width / 2, -height / 2, width, height)
  }]
}

function paint(name, scale) {
  const [width, height, , draw] = ART[name]
  const canvas = document.createElement('canvas')
  canvas.width = width * scale
  canvas.height = height * scale
  const g = canvas.getContext('2d')
  g.scale(scale, scale)
  g.translate(width / 2, height / 2)
  draw(g)
  return canvas
}
