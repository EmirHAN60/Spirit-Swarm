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

function drawWall(g, isBroken) {
  const random = noise(isBroken ? 5 : 9)
  for (let i = 0; i < 13; i++) {
    const x = -150 + i * 25, top = -34 - random() * 18, lean = (random() - 0.5) * 12
    if (isBroken && i % 3 === 1) continue
    const height = isBroken ? top * 0.55 : top
    shape(g, NIGHT, null, 0, poly([x - 15, 32], [x - 13 + lean, height + 12], [x + lean, height - 6], [x + 13 + lean, height + 12], [x + 15, 32]))
    shape(g, i % 2 ? BARK : '#40304c', null, 0, poly([x - 11, 30], [x - 9 + lean, height + 14], [x + lean, height + 1], [x + 5 + lean, height + 14], [x + 4, 30]))
    shape(g, null, BARKLIGHT, 1.5, line([x - 6 + lean, height + 16], [x - 7, 24]))
  }
  for (const y of [-12, 14]) {
    shape(g, null, NIGHT, 11, q => { q.moveTo(-156, y); q.bezierCurveTo(-60, y - 14, 50, y + 12, 156, y - 4) })
    shape(g, null, '#6b4f5c', 5.5, q => { q.moveTo(-156, y - 1); q.bezierCurveTo(-60, y - 15, 50, y + 11, 156, y - 5) })
  }
  for (let i = 0; i < 9; i++) {
    const x = -132 + i * 33 + random() * 10, y = -4 + random() * 14
    shape(g, LIME, null, 0, poly([x, y - 8], [x + 4, y], [x, y + 7], [x - 4, y]))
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

function drawGate(g, form) {
  const main = TINT[form]
  const curtain = g.createLinearGradient(0, -48, 0, 50)
  curtain.addColorStop(0, main + '18'); curtain.addColorStop(0.5, main + '60'); curtain.addColorStop(1, main + 'd0')
  g.fillStyle = curtain
  g.fillRect(-58, -44, 116, 92)
  for (let i = 0; i < 9; i++) shape(g, null, main + '70', 1.5, line([-52 + i * 13, 48], [-52 + i * 13, 10 - (i * 37 % 40)]))
  for (const side of [-1, 1]) {
    shape(g, '#141c2b', null, 0, poly([side * 73, 52], [side * 70, -48], [side * 56, -50], [side * 53, 52]))
    shape(g, side < 0 ? '#6d8494' : '#4f6474', null, 0, poly([side * 70, 49], [side * 67, -44], [side * 58, -46], [side * 57, 49]))
    for (const y of [-22, 4, 30]) shape(g, null, '#26384a', 1.6, line([side * 69, y], [side * 57, y + 2]))
    halo(g, side * 63, -52, 16, main, 'cc')
    shape(g, main, null, 0, poly([side * 63, -63], [side * 69, -53], [side * 63, -43], [side * 57, -53]))
  }
  shape(g, 'rgba(10,14,26,.72)', main, 3, oval(0, 0, 29, 29))
  drawEmblem(g, form, 20, main)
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

// MARK: The forest

function drawPath(g, variant) {
  const random = noise(31 + variant * 17)
  g.fillStyle = '#1a3436'
  g.fillRect(-170, -32, 340, 64)
  let x = -164
  let row = 0
  for (const y of [-31, 1]) {
    x = -166 + (row + variant) % 2 * -16
    while (x < 160) {
      const width = 34 + random() * 26, tone = ['#375860', '#3d626a', '#325058', '#42696c'][Math.floor(random() * 4)]
      shape(g, '#16282d', null, 0, q => q.roundRect(x + 1, y + 1, width - 1, 30, 5))
      shape(g, tone, null, 0, q => q.roundRect(x + 2, y + 1, width - 4, 26, 5))
      shape(g, 'rgba(200,240,225,.12)', null, 0, q => q.roundRect(x + 4, y + 2, width - 10, 5, 3))
      if (random() < 0.3) shape(g, '#3c7458', null, 0, oval(x + 8 + random() * 20, y + 5 + random() * 16, 5 + random() * 5, 3))
      x += width
    }
    row++
  }
}

function drawTree(g, variant) {
  const lean = variant ? 8 : -6
  shape(g, '#0f1d24', null, 0, q => { q.moveTo(-15, 88); q.quadraticCurveTo(-5, 40, -7 + lean, -10); q.lineTo(9 + lean, -10); q.quadraticCurveTo(8, 50, 18, 88) })
  shape(g, '#2b3c42', null, 0, q => { q.moveTo(-8, 86); q.quadraticCurveTo(-1, 40, -3 + lean, -10); q.lineTo(1 + lean, -10); q.quadraticCurveTo(3, 50, 2, 86) })
  const tones = variant ? ['#123c3c', '#1a5450', '#267066'] : ['#17324a', '#1f4a5f', '#2d6876']
  for (const [x, y, r, tone] of [[-24, -14, 28, 0], [26, -18, 27, 0], [0, -32, 38, 0], [-20, -24, 22, 1], [18, -34, 25, 1], [-4, -50, 25, 1], [-14, -44, 13, 2], [12, -56, 11, 2]]) {
    shape(g, tones[tone], null, 0, oval(x + lean, y, r, r * 0.82))
  }
}

function drawStone(g) {
  shape(g, '#0f1b24', null, 0, poly([-24, 32], [-20, -16], [-6, -34], [14, -28], [22, 32]))
  shape(g, '#4c6470', null, 0, poly([-20, 30], [-16, -14], [-5, -29], [3, -26], [0, 30]))
  shape(g, '#344955', null, 0, poly([3, -26], [12, -23], [18, 30], [0, 30]))
  shape(g, '#3c7458', null, 0, q => { q.moveTo(-18, 6); q.quadraticCurveTo(-8, 14, 0, 4); q.quadraticCurveTo(10, 16, 17, 10); q.lineTo(19, 32); q.lineTo(-22, 32) })
  shape(g, null, '#9fe8d6', 2, q => q.arc(-7, -8, 5, 0, Math.PI * 1.5))
}

function drawMushrooms(g) {
  for (const [x, y, size] of [[-14, 10, 0.8], [12, 8, 1], [0, -2, 1.25]]) {
    halo(g, x, y - 8 * size, 18 * size, '#8df0dc', '77')
    shape(g, '#cfe9dd', null, 0, q => q.roundRect(x - 3 * size, y - 6 * size, 6 * size, 16 * size, 3))
    shape(g, '#2fa694', null, 0, q => { q.moveTo(x - 12 * size, y - 4 * size); q.quadraticCurveTo(x - 9 * size, y - 19 * size, x, y - 19 * size); q.quadraticCurveTo(x + 9 * size, y - 19 * size, x + 12 * size, y - 4 * size) })
    shape(g, '#b9fff0', null, 0, oval(x - 3 * size, y - 12 * size, 2.4 * size, 1.8 * size))
  }
}

function drawFern(g) {
  for (let i = -3; i <= 3; i++) {
    const turn = i * 0.36
    shape(g, null, i % 2 ? '#1f5a50' : '#2f7a66', 4.5, q => { q.moveTo(0, 18); q.quadraticCurveTo(Math.sin(turn) * 18, -4, Math.sin(turn) * 34, 4 - Math.cos(turn) * 24) })
  }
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

const ART = {
  imp: [40, 38, 0.86, drawImp],
  brute: [112, 108, 0.9, drawBrute],
  hexer: [56, 70, 0.92, drawHexer],
  wall: [330, 96, 0.84, g => drawWall(g, false)],
  wallbroken: [330, 96, 0.84, g => drawWall(g, true)],
  cord: [330, 36, 0.5, g => drawCord(g, false)],
  cordcut: [330, 36, 0.5, g => drawCord(g, true)],
  shrine: [240, 210, 0.86, g => drawShrine(g, false)],
  shrinebroken: [240, 210, 0.86, g => drawShrine(g, true)],
  shield: [260, 260, 0.62, drawShield],
  path0: [340, 64, 0.5, g => drawPath(g, 0)],
  path1: [340, 64, 0.5, g => drawPath(g, 1)],
  tree0: [130, 184, 0.95, g => drawTree(g, 0)],
  tree1: [130, 184, 0.95, g => drawTree(g, 1)],
  stone: [52, 72, 0.92, drawStone],
  mushrooms: [64, 56, 0.86, drawMushrooms],
  fern: [80, 50, 0.86, drawFern],
  shadow: [64, 64, 0.5, g => halo(g, 0, 0, 32, '#050a12', 'b0')],
  glow: [96, 96, 0.5, g => { halo(g, 0, 0, 48, '#ffffff', 'cc') }],
  soul: [28, 28, 0.5, g => { halo(g, 0, 0, 14, '#ffffff', 'bb'); shape(g, '#ffffff', null, 0, poly([0, -7], [4, 0], [0, 7], [-4, 0])) }],
  slash: [48, 12, 0.5, g => shape(g, '#ffffff', null, 0, q => { q.moveTo(-24, 0); q.quadraticCurveTo(4, -7, 24, 0); q.quadraticCurveTo(4, 7, -24, 0) })],
  thread: [32, 10, 0.5, g => { const l = g.createLinearGradient(0, -5, 0, 5); l.addColorStop(0, '#ffffff00'); l.addColorStop(0.5, '#ffffff'); l.addColorStop(1, '#ffffff00'); g.fillStyle = l; g.fillRect(-16, -5, 32, 10) }],
  target: [120, 120, 0.5, g => { shape(g, 'rgba(195,245,63,.22)', LIME, 4, oval(0, 0, 56, 56)); shape(g, null, LIME, 2, oval(0, 0, 40, 40)); for (let i = 0; i < 4; i++) { g.save(); g.rotate(i * Math.PI / 2); shape(g, LIME, null, 0, poly([-8, -57], [8, -57], [0, -40])); g.restore() } }],
  fill: [120, 120, 0.5, g => shape(g, LIME, null, 0, oval(0, 0, 56, 56))],
  armor1: [32, 32, 0.5, g => shape(g, null, '#fff0c4', 1.6, q => q.arc(0, 0, 13, Math.PI * 0.15, Math.PI * 0.85))],
  armor2: [32, 32, 0.5, g => shape(g, null, '#fff0c4', 3, q => q.arc(0, 0, 13, Math.PI * 0.15, Math.PI * 0.85))],
  circle: [140, 140, 0.5, g => { shape(g, '#ffffff22', '#ffffff', 3, oval(0, 0, 66, 66)); g.setLineDash([10, 9]); shape(g, null, '#ffffffaa', 2, oval(0, 0, 54, 54)); g.setLineDash([]) }]
}
for (const form of FORMS) {
  ART['gate-' + form] = [156, 128, 0.88, g => { g.translate(0, 8); drawGate(g, form) }]
  ART['obelisk-' + form] = [124, 126, 0.9, g => drawObelisk(g, form, false)]
  ART['obelisk-' + form + '-lit'] = [124, 126, 0.9, g => drawObelisk(g, form, true)]
  ART['emblem-' + form] = [44, 44, 0.5, g => drawEmblem(g, form, 19, TINT[form])]
}
for (const skin of SKINS) for (const form of ['none', ...FORMS]) ART[`spirit-${skin}-${form}`] = [48, 48, 0.76, g => drawSpirit(g, skin, form)]
for (const aura of AURAS) ART['aura-' + aura] = [200, 200, 0.5, g => drawAura(g, aura)]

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
