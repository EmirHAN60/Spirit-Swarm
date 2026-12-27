// Every picture of the game, drawn by code. Tools/export-art.js saves the same pictures for the iPhone version.
// Each entry: width, height, where its feet are (0 top, 1 bottom), and how to draw it. The origin is the middle.
const TINT = { none: '#f4efd9', air: '#6fe4ff', fire: '#ff6250', earth: '#ffbb3d', lightning: '#b592ff' }
const DEEP = { none: '#a99f86', air: '#1f8fbd', fire: '#b3202a', earth: '#b8701a', lightning: '#6340c9' }
const PALE = { none: '#ffffff', air: '#e6fbff', fire: '#ffe0c9', earth: '#fff0c4', lightning: '#f0e8ff' }
const LIME = '#c3f53f', NIGHT = '#1b1226', BARK = '#33243f', BARKLIGHT = '#574067'
const BONE = '#efe3c8', BONESHADE = '#b9a58c', LACQUER = '#8c2f45', LACQUERLIGHT = '#c4566a', RIM = '#8f72b8'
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

/// A small guardian: its look is the body, its form is the crest, and a pale mask with dark eyes makes each one readable in a crowd.
function drawSpirit(g, skin, form) {
  const main = TINT[form], deep = DEEP[form], pale = PALE[form]
  halo(g, 0, 2, 23, main, '3c')
  // The shadow on the ground belongs to the picture, so a full swarm needs no second sprite for each spirit.
  g.save(); g.translate(0, 13.5); g.scale(1, 0.36); halo(g, 0, 0, 13, '#07051a', 'd8'); g.restore()
  drawCrest(g, form, main, deep, pale)
  // The form also changes the build: air is slender, fire leans up, earth is broad and low, lightning is lean and sharp.
  const [wide, high, down] = { none: [1, 1, 0], air: [0.84, 1.02, -1], fire: [0.94, 1.04, 0], earth: [1.2, 0.86, 2.5], lightning: [0.82, 1.08, 0] }[form]
  g.save()
  g.translate(0, down)
  g.scale(wide, high)
  const body = g.createLinearGradient(0, -14, 0, 15)
  body.addColorStop(0, pale); body.addColorStop(0.45, main); body.addColorStop(1, deep)
  // A dark edge around each part keeps neighbours apart.
  const part = (fill, path) => { shape(g, NIGHT, NIGHT, 3, path); shape(g, fill, null, 0, path) }
  let eyeY = 1
  if (skin === 'wisp') {
    part(body, q => { q.moveTo(2, -18); q.bezierCurveTo(4, -10, 12, -6, 11, 4); q.bezierCurveTo(10, 13, -10, 13, -11, 4); q.bezierCurveTo(-12, -5, -3, -8, 2, -18) })
  } else if (skin === 'leaf') {
    part(deep, q => { q.moveTo(0, -6); q.quadraticCurveTo(-13, -9, -13, -18); q.quadraticCurveTo(-2, -17, 0, -6) })
    part(pale, q => { q.moveTo(0, -6); q.quadraticCurveTo(12, -8, 14, -16); q.quadraticCurveTo(3, -17, 0, -6) })
    part(body, oval(0, 3, 11, 10))
  } else if (skin === 'lantern') {
    part(deep, q => q.roundRect(-6, -13, 12, 5, 2))
    part(body, q => q.roundRect(-10, -9, 20, 20, 7))
    shape(g, null, deep, 1.6, line([-9, -5], [9, -5]))
    shape(g, null, deep, 1.6, line([-9, 9], [9, 9]))
    shape(g, null, pale, 1.6, q => q.arc(0, -14, 4, Math.PI, 0))
    eyeY = 2
  } else if (skin === 'fox') {
    part(main, q => { q.moveTo(5, 9); q.quadraticCurveTo(21, 10, 17, -8); q.quadraticCurveTo(12, 2, 3, 3) })
    shape(g, pale, null, 0, oval(16.5, -5, 2.6, 4, 0.2))
    part(body, q => { q.moveTo(-11, -16); q.lineTo(-3, -8); q.lineTo(3, -8); q.lineTo(11, -16); q.quadraticCurveTo(13, 2, 0, 13); q.quadraticCurveTo(-13, 2, -11, -16) })
    eyeY = 0
  } else {
    part(pale, q => { q.arc(0, -11, 8, 0.15, Math.PI - 0.15); q.quadraticCurveTo(0, -5, 7.9, -10) })
    part(body, oval(0, 4, 10, 9.5))
    shape(g, pale, null, 0, oval(0, -14, 1.8, 1.8))
    eyeY = 3
  }
  shape(g, '#fffaf0', null, 0, q => { q.moveTo(-8, eyeY - 4); q.quadraticCurveTo(0, eyeY - 7, 8, eyeY - 4); q.quadraticCurveTo(8.5, eyeY + 4, 0, eyeY + 7.5); q.quadraticCurveTo(-8.5, eyeY + 4, -8, eyeY - 4) })
  shape(g, NIGHT, null, 0, poly([-6.8, eyeY - 2.4], [-1.4, eyeY + 0.4], [-2.6, eyeY + 2.6], [-6, eyeY + 1.4]))
  shape(g, NIGHT, null, 0, poly([6.8, eyeY - 2.4], [1.4, eyeY + 0.4], [2.6, eyeY + 2.6], [6, eyeY + 1.4]))
  g.restore()
  drawBrow(g, form, main, deep, pale, eyeY + down)
}
/// What sticks out of the crowd: long wings, a burning mane, stone shoulders or jagged horns.
function drawCrest(g, form, main, deep, pale) {
  const part = (fill, path) => { shape(g, NIGHT, NIGHT, 3, path); shape(g, fill, null, 0, path) }
  if (form === 'fire') {
    part(deep, q => { q.moveTo(-14, 8); q.quadraticCurveTo(-21, -4, -14, -16); q.quadraticCurveTo(-11, -10, -8, -11); q.quadraticCurveTo(-7, -20, 1, -23); q.quadraticCurveTo(1, -16, 7, -12); q.quadraticCurveTo(10, -11, 13, -18); q.quadraticCurveTo(21, -4, 14, 8) })
    shape(g, '#ff9440', null, 0, q => { q.moveTo(-12, 6); q.quadraticCurveTo(-17, -3, -13, -11); q.quadraticCurveTo(-9, -6, -6, -8); q.quadraticCurveTo(-5, -16, 0, -19); q.quadraticCurveTo(1, -13, 6, -8); q.quadraticCurveTo(10, -7, 12.5, -12); q.quadraticCurveTo(17, -3, 12, 6) })
    return
  }
  for (const side of [-1, 1]) {
    if (form === 'air') {
      for (const [fill, tip, low, back] of [[main, -17, 1, -5], [pale, -4, 6, 0]]) part(fill, q => { q.moveTo(side * 6, low + 2); q.quadraticCurveTo(side * 15, low + 2, side * 23, tip); q.quadraticCurveTo(side * 14, tip + 5, side * 6, back) })
    } else if (form === 'earth') {
      part('#8f7a5c', poly([side * 7, -6], [side * 14, -11], [side * 22, -5], [side * 21, 8], [side * 10, 11]))
      shape(g, '#cdb48a', null, 0, poly([side * 9, -6], [side * 14, -9.5], [side * 20, -4.5], [side * 12, -2]))
    } else if (form === 'lightning') {
      part(main, poly([side * 4, -6], [side * 11, -12], [side * 8, -15], [side * 20, -23], [side * 15, -14], [side * 19, -12], [side * 10, 0]))
      shape(g, pale, null, 0, poly([side * 7, -7], [side * 13, -12], [side * 11, -14.5], [side * 16, -18.5], [side * 13, -13], [side * 15.5, -11.5]))
      part(pale, poly([side * 8, 5], [side * 15, 2], [side * 13, 6], [side * 19, 8], [side * 9, 10]))
    }
  }
}
/// The mark on the forehead: a feather, a flame, a slab of stone or a bolt.
function drawBrow(g, form, main, deep, pale, y) {
  if (form === 'air') shape(g, deep, null, 0, q => { q.moveTo(-6, y - 5.5); q.quadraticCurveTo(0, y - 10, 6, y - 5.5); q.quadraticCurveTo(0, y - 7, -6, y - 5.5) })
  else if (form === 'fire') shape(g, '#ffd27a', NIGHT, 1, q => { q.moveTo(0, y - 13); q.quadraticCurveTo(4.5, y - 7, 0, y - 3.4); q.quadraticCurveTo(-4.5, y - 7, 0, y - 13) })
  else if (form === 'earth') {
    shape(g, '#b0946a', NIGHT, 1.8, poly([-12, y - 3.5], [-10, y - 11], [9, y - 12], [12, y - 3.5]))
    shape(g, null, '#e7c583', 1.6, line([-8.5, y - 9.4], [7.6, y - 10.2]))
  } else if (form === 'lightning') shape(g, pale, NIGHT, 1, poly([2, y - 14], [-4, y - 6.5], [-0.5, y - 6.5], [-2, y - 1], [4, y - 8.5], [0.6, y - 8.5]))
  else shape(g, deep, null, 0, poly([0, y - 5.6], [1.7, y - 2.6], [0, y - 0.8], [-1.7, y - 2.6]))
}
/// The smallest foe: a horned shadow behind a cracked bone mask. The second kind has one crooked horn.
function drawImp(g, isCrooked) {
  const body = poly([-15, 13], [-14, 1], [-18, -6], [-9, -8], [9, -8], [18, -6], [14, 1], [15, 13], [8, 9], [4, 15], [0, 10], [-4, 15], [-8, 9])
  shape(g, RIM, RIM, 3.2, body)
  shape(g, NIGHT, null, 0, body)
  for (const side of isCrooked ? [1] : [-1, 1]) {
    const horn = isCrooked
      ? q => { q.moveTo(-4, -8); q.quadraticCurveTo(-3, -18, 7, -18); q.quadraticCurveTo(3, -13, 5, -8) }
      : q => { q.moveTo(side * 3, -8); q.quadraticCurveTo(side * 13, -8, side * 11, -18); q.quadraticCurveTo(side * 17, -8, side * 9, -4) }
    shape(g, NIGHT, NIGHT, 3, horn)
    shape(g, BONE, null, 0, horn)
  }
  shape(g, isCrooked ? '#d8b9a4' : BONE, NIGHT, 1.6, q => { q.moveTo(-10, -7); q.quadraticCurveTo(0, -11, 10, -7); q.quadraticCurveTo(10, 3, 5, 8); q.lineTo(-5, 8); q.quadraticCurveTo(-10, 3, -10, -7) })
  for (const side of [-1, 1]) {
    shape(g, NIGHT, null, 0, poly([side * 8.4, -5.4], [side * 1, -1.6], [side * 3, 2.2], [side * 7.6, 0.6]))
    shape(g, LIME, null, 0, oval(side * 5, -1.4, 1.9, 1.5))
  }
  shape(g, NIGHT, null, 0, poly([-4.5, 4], [4.5, 4], [3, 7.4], [1.4, 5.6], [0, 7.4], [-1.4, 5.6], [-3, 7.4]))
  shape(g, null, BONESHADE, 1.2, line([1.5, -8.5], [3.4, -5], [1.6, -3]))
}
/// The heavy one: helmet with a wide crest, iron mask and shoulder plates tied with glowing cords.
function drawBrute(g) {
  const body = poly([-38, 46], [-42, 12], [-50, 2], [-46, -20], [-26, -30], [26, -30], [46, -20], [50, 2], [42, 12], [38, 46], [15, 46], [11, 32], [-11, 32], [-15, 46])
  shape(g, RIM, RIM, 4, body)
  shape(g, NIGHT, null, 0, body)
  shape(g, BARK, null, 0, poly([-32, 40], [-34, 8], [34, 8], [32, 40], [19, 40], [14, 28], [-14, 28], [-19, 40]))
  // Breastplate in rows.
  shape(g, LACQUER, null, 0, poly([-25, -20], [25, -20], [23, 22], [-23, 22]))
  shape(g, LACQUERLIGHT, null, 0, poly([-25, -20], [-6, -20], [-8, 22], [-23, 22]))
  for (const y of [-6, 4, 14]) { shape(g, null, NIGHT, 2.4, line([-24, y], [24, y])); shape(g, null, LIME, 1.6, line([-17, y + 5], [-12, y + 5])); shape(g, null, LIME, 1.6, line([12, y + 5], [17, y + 5])) }
  for (const side of [-1, 1]) {
    const plate = poly([side * 23, -27], [side * 45, -20], [side * 53, 4], [side * 31, 11])
    shape(g, NIGHT, NIGHT, 3.4, plate)
    shape(g, side < 0 ? LACQUERLIGHT : LACQUER, null, 0, plate)
    shape(g, null, NIGHT, 2.4, line([side * 26, -15], [side * 48, -10]))
    shape(g, null, NIGHT, 2.4, line([side * 28, -3], [side * 51, 0]))
    shape(g, NIGHT, null, 0, oval(side * 44, 18, 9.5, 9))
    shape(g, BARKLIGHT, null, 0, oval(side * 43, 16, 6.5, 6))
    // The crest: two broad golden horns.
    const horn = q => { q.moveTo(side * 5, -35); q.quadraticCurveTo(side * 28, -34, side * 34, -53); q.quadraticCurveTo(side * 37, -26, side * 9, -27) }
    shape(g, NIGHT, NIGHT, 3.4, horn)
    shape(g, '#e8b04b', null, 0, horn)
  }
  shape(g, NIGHT, NIGHT, 3, q => { q.moveTo(-23, -18); q.quadraticCurveTo(-21, -44, 0, -45); q.quadraticCurveTo(21, -44, 23, -18) })
  shape(g, '#57415f', null, 0, q => { q.moveTo(-21, -21); q.quadraticCurveTo(-19, -42, 0, -43); q.quadraticCurveTo(19, -42, 21, -21) })
  shape(g, '#7b6288', null, 0, q => { q.moveTo(-19, -22); q.quadraticCurveTo(-17, -39, -3, -42); q.quadraticCurveTo(-9, -32, -9, -22) })
  shape(g, BONE, NIGHT, 2, q => { q.moveTo(-15, -25); q.lineTo(15, -25); q.lineTo(12, -8); q.lineTo(0, -1); q.lineTo(-12, -8); q.closePath() })
  for (const side of [-1, 1]) {
    shape(g, NIGHT, null, 0, poly([side * 13, -23], [side * 2, -18], [side * 4, -14], [side * 12, -16]))
    shape(g, LIME, null, 0, poly([side * 11, -20.5], [side * 4, -17.6], [side * 9, -16.6]))
    shape(g, BONE, NIGHT, 1.2, poly([side * 4, -8], [side * 7, -14], [side * 8.5, -7]))
  }
  shape(g, NIGHT, null, 0, poly([-7, -9], [7, -9], [4, -5], [-4, -5]))
}
/// The caster: a wide hat, one paper seal over the face and a staff with its orb.
function drawHexer(g) {
  halo(g, 15, -15, 15, LIME, '66')
  const robe = q => { q.moveTo(0, -20); q.quadraticCurveTo(15, -8, 15, 12); q.lineTo(20, 29); q.lineTo(11, 24); q.lineTo(5, 32); q.lineTo(0, 24); q.lineTo(-5, 32); q.lineTo(-11, 24); q.lineTo(-20, 29); q.lineTo(-15, 12); q.quadraticCurveTo(-15, -8, 0, -20) }
  shape(g, RIM, RIM, 3.2, robe)
  shape(g, '#251a4a', null, 0, robe)
  shape(g, '#43317a', null, 0, q => { q.moveTo(-2, -16); q.quadraticCurveTo(-13, -4, -13, 12); q.lineTo(-16, 24); q.lineTo(-9, 20); q.quadraticCurveTo(-7, 0, -2, -16) })
  shape(g, null, LIME, 1.8, line([-13, 13], [0, 17], [13, 13]))
  shape(g, NIGHT, NIGHT, 5, line([17, 29], [17, -12]))
  shape(g, null, '#9a7b52', 2.4, line([17, 29], [17, -10]))
  shape(g, NIGHT, null, 0, oval(17, -15, 7.6, 7.6))
  shape(g, LIME, null, 0, oval(17, -15, 5.4, 5.4))
  shape(g, '#f8ffe0', null, 0, oval(15.6, -16.6, 2, 2))
  shape(g, '#0e0815', null, 0, oval(-2, -10, 9, 9))
  shape(g, LIME, null, 0, oval(-6.4, -10, 1.6, 2.4))
  shape(g, LIME, null, 0, oval(4.6, -10, 1.6, 2.4))
  shape(g, BONE, null, 0, poly([-4.4, -15], [2.4, -15], [2.8, 3], [-4, 4]))
  shape(g, null, LACQUER, 1.5, line([-1, -12], [-1, -1]))
  shape(g, null, LACQUER, 1.5, line([-3, -8], [1.2, -8]))
  const hat = q => { q.moveTo(-25, -13); q.quadraticCurveTo(-9, -19, -2, -33); q.quadraticCurveTo(5, -19, 21, -13); q.quadraticCurveTo(-2, -20, -25, -13) }
  shape(g, NIGHT, NIGHT, 3.4, hat)
  shape(g, '#c79a55', null, 0, hat)
  shape(g, '#edc98a', null, 0, q => { q.moveTo(-22, -14.6); q.quadraticCurveTo(-9, -19, -2, -32); q.quadraticCurveTo(-3, -22, -6, -17.6); q.quadraticCurveTo(-14, -17, -22, -14.6) })
}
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

/// The sign of a form shows its attack: blades of wind, a bursting ember, a warding stone, a bolt that branches.
function drawEmblem(g, form, size, color) {
  g.save()
  g.scale(size / 20, size / 20)
  if (form === 'air') {
    for (const [y, w, thick] of [[-13, 17, 9], [0, 13, 7], [11, 8, 5]]) shape(g, color, null, 0, q => { q.moveTo(-w, y + 8); q.quadraticCurveTo(0, y - 11, w, y + 8); q.quadraticCurveTo(0, y - 11 + thick * 1.7, -w, y + 8) })
  } else if (form === 'fire') {
    shape(g, color, null, 0, q => { q.moveTo(1, -13); q.bezierCurveTo(3, -6, 11, -3, 9, 6); q.bezierCurveTo(7, 14, -7, 14, -9, 6); q.bezierCurveTo(-10, 1, -6, -2, -5, -6); q.bezierCurveTo(-2, -4, 0, -7, 1, -13) })
    for (let i = 0; i < 8; i++) { const turn = i * Math.PI / 4 + 0.39; shape(g, null, color, 3.4, line([Math.cos(turn) * 15, Math.sin(turn) * 15 + 1], [Math.cos(turn) * 19.5, Math.sin(turn) * 19.5 + 1])) }
  } else if (form === 'earth') {
    shape(g, null, color, 3.6, poly([0, -18], [15.5, -9], [15.5, 9], [0, 18], [-15.5, 9], [-15.5, -9]))
    shape(g, color, null, 0, poly([0, -10], [8.6, -5], [8.6, 5], [0, 10], [-8.6, 5], [-8.6, -5]))
  } else {
    shape(g, color, null, 0, poly([4, -19], [-11, 3], [-2, 3], [-5, 19], [12, -5], [2, -5]))
    for (const side of [-1, 1]) {
      shape(g, null, color, 2.6, line([side * 7, side * -5], [side * 11, side * -13], [side * 16, side * -11]))
      shape(g, color, null, 0, oval(side * 17, side * -11, 3.6, 3.6))
    }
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
  // The plate behind the sign has another outline in each form: a drop of wind, a burst, a block, a splinter.
  const plate = size => {
    if (form === 'air') return q => { q.moveTo(0, 14 - size * 1.25); q.bezierCurveTo(size * 0.7, 14 - size * 0.7, size * 1.35, 14 + size * 0.1, size * 0.75, 14 + size * 0.75); q.quadraticCurveTo(0, 14 + size * 1.3, -size * 0.75, 14 + size * 0.75); q.bezierCurveTo(-size * 1.35, 14 + size * 0.1, -size * 0.7, 14 - size * 0.7, 0, 14 - size * 1.25) }
    const [corners, inner] = { fire: [20, 0.84], earth: [6, 1], lightning: [8, 0.78] }[form]
    return poly(...Array.from({ length: corners }, (_, i) => { const turn = i / corners * Math.PI * 2 - Math.PI / 2, far = size * (inner < 1 ? (i % 2 ? inner : 1.16) : 1.1); return [Math.cos(turn) * far, 14 + Math.sin(turn) * far] }))
  }
  shape(g, 'rgba(12,9,28,.86)', main, 3.5, plate(26))
  g.save(); g.translate(0, 14); drawEmblem(g, form, 16, pale); g.restore()
}

/// Dark while it is corrupted. Once it is free, the same shrine stands in red and gold with a warm light inside.
function drawShrine(g, isFree) {
  halo(g, 0, -10, 118, isFree ? '#ffd98a' : LIME, isFree ? '99' : '55')
  const wall = isFree ? '#a83248' : '#4c3b5b', light = isFree ? '#e2606a' : '#6e5880', roof = isFree ? '#2f6f7c' : '#4c3b5b', roofLight = isFree ? '#58a7ab' : '#6e5880'
  shape(g, NIGHT, null, 0, poly([-104, 84], [-92, 56], [92, 56], [104, 84]))
  shape(g, isFree ? '#8a7a94' : '#4c3b5b', null, 0, poly([-97, 80], [-88, 60], [88, 60], [97, 80]))
  for (const side of [-1, 1]) {
    shape(g, NIGHT, null, 0, poly([side * 82, 62], [side * 78, -58], [side * 48, -58], [side * 46, 62]))
    shape(g, side < 0 ? light : wall, null, 0, poly([side * 77, 58], [side * 73, -52], [side * 53, -52], [side * 51, 58]))
    for (const y of [18, 38]) shape(g, null, isFree ? '#ffd27a' : NIGHT, 2, line([side * 76, y], [side * 52, y + 2]))
  }
  shape(g, NIGHT, null, 0, poly([-106, -54], [-88, -82], [-40, -72], [0, -96], [40, -72], [88, -82], [106, -54], [84, -46], [-84, -46]))
  shape(g, roofLight, null, 0, poly([-96, -57], [-84, -74], [-39, -64], [0, -86], [0, -53], [-82, -51]))
  shape(g, roof, null, 0, poly([96, -57], [84, -74], [39, -64], [0, -86], [0, -53], [82, -51]))
  if (isFree) shape(g, '#ffd27a', null, 0, poly([-84, -50], [84, -50], [80, -45], [-80, -45]))
  shape(g, isFree ? '#ffc862' : '#0d0714', NIGHT, isFree ? 3 : 0.1, q => { q.moveTo(-42, 60); q.lineTo(-42, -10); q.quadraticCurveTo(0, -54, 42, -10); q.lineTo(42, 60) })
  if (isFree) {
    halo(g, 0, 14, 56, '#fffbe8', 'ff')
    shape(g, '#ffffff', null, 0, poly([0, -16], [7, 5], [28, 12], [7, 19], [0, 42], [-7, 19], [-28, 12], [-7, 5]))
    return
  }
  halo(g, 0, 8, 46, LIME, 'cc')
  // A slanted evil eye with thorns. An upright oval would look like the number 0.
  const lid = q => { q.moveTo(-34, 2); q.quadraticCurveTo(-8, -14, 0, 4); q.quadraticCurveTo(8, -14, 34, 2); q.quadraticCurveTo(16, 34, 0, 26); q.quadraticCurveTo(-16, 34, -34, 2) }
  for (const side of [-1, 1]) for (const [x, y, long] of [[10, -10, 13], [21, -9, 15], [31, -4, 13]]) {
    shape(g, LIME, NIGHT, 1.4, poly([side * (x - 4), y + 4], [side * (x + long * 0.45), y - long], [side * (x + 4), y + 5]))
  }
  shape(g, NIGHT, LIME, 3, lid)
  for (const side of [-1, 1]) {
    shape(g, LIME, null, 0, poly([side * 28, 4], [side * 6, 9], [side * 11, 19], [side * 20, 17]))
    shape(g, NIGHT, null, 0, poly([side * 17, 6], [side * 14, 17], [side * 19, 11]))
  }
}
/// The one thing between the swarm and the shrine: a curtain of light on a holy rope. `state` 0 whole, 1 and 2 cracked, 3 gone.
function drawSeal(g, state) {
  const random = noise(77), hot = state === 0 ? LIME : state === 1 ? '#ffd35c' : '#ff8a5c'
  if (state < 3) {
    const veil = g.createLinearGradient(0, -66, 0, 74)
    veil.addColorStop(0, hot + '30'); veil.addColorStop(0.5, hot + '66'); veil.addColorStop(1, hot + 'b0')
    shape(g, veil, null, 0, q => { q.moveTo(-138, -60); q.quadraticCurveTo(0, -34, 138, -60); q.lineTo(138, 76); q.lineTo(-138, 76) })
    for (let i = -4; i <= 4; i++) shape(g, null, hot + '55', 1.6, line([i * 30, -48 + Math.abs(i) * -2], [i * 30, 74]))
    // The great sign in the middle.
    shape(g, hot + '40', hot, 4, oval(0, 14, 46, 46))
    shape(g, null, '#f8ffe0', 2, oval(0, 14, 37, 37))
    for (let i = 0; i < 8; i++) { const turn = i * Math.PI / 4; shape(g, null, hot, 3, line([Math.cos(turn) * 15, 14 + Math.sin(turn) * 15], [Math.cos(turn) * 34, 14 + Math.sin(turn) * 34])) }
    shape(g, '#f8ffe0', null, 0, oval(0, 14, 9, 9))
    // Cracks run out from the middle, twice as many in the second state.
    for (let i = 0; i < state * 7; i++) {
      const turn = i * Math.PI * 2 / (state * 7) + random() * 0.4, points = [[0, 14]]
      for (let far = 18; far < 74 + state * 34; far += 17) points.push([clampTo(Math.cos(turn + (random() - 0.5) * 0.5) * far * 1.3, 134), Math.max(-36, clampTo(14 + Math.sin(turn + (random() - 0.5) * 0.5) * far * 0.8, 72))])
      shape(g, null, NIGHT, 5, line(...points))
      shape(g, null, '#ffffff', 2.2, line(...points))
    }
    if (state === 2) for (const [x, y] of [[-88, -8], [74, 36], [98, -20], [-54, 52]]) shape(g, NIGHT + 'd0', '#ffffff', 2, poly([x - 13, y - 5], [x + 3, y - 15], [x + 15, y + 2], [x - 1, y + 14]))
  }
  for (const side of [-1, 1]) {
    shape(g, NIGHT, null, 0, poly([side * 156, 82], [side * 153, -76], [side * 131, -76], [side * 128, 82]))
    shape(g, side < 0 ? LACQUERLIGHT : LACQUER, null, 0, poly([side * 151, 78], [side * 149, -71], [side * 135, -71], [side * 133, 78]))
    shape(g, NIGHT, null, 0, poly([side * 162, -72], [side * 158, -88], [side * 126, -88], [side * 122, -72]))
    shape(g, '#e8b04b', null, 0, poly([side * 157, -76], [side * 154, -84], [side * 130, -84], [side * 127, -76]))
    shape(g, NIGHT, null, 0, poly([side * 160, 84], [side * 157, 62], [side * 127, 62], [side * 124, 84]))
    shape(g, '#4c3b5b', null, 0, poly([side * 156, 81], [side * 154, 66], [side * 130, 66], [side * 128, 81]))
  }
  const rope = state < 3 ? [q => { q.moveTo(-138, -62); q.quadraticCurveTo(0, -34, 138, -62) }] : [q => { q.moveTo(-138, -62); q.quadraticCurveTo(-112, -30, -114, 14) }, q => { q.moveTo(138, -62); q.quadraticCurveTo(116, -34, 119, -2) }]
  for (const path of rope) { shape(g, null, NIGHT, 15, path); shape(g, null, '#e6cf9c', 10, path); g.setLineDash([3, 8]); shape(g, null, '#a07f4c', 10, path); g.setLineDash([]) }
  if (state < 3) for (let i = 0; i < 6; i++) {
    if (state > 0 && i === 1 || state > 1 && i === 4) continue
    const x = -95 + i * 38, y = -50 + 14 * (1 - (x / 138) ** 2)
    shape(g, '#fff8ea', NIGHT, 1.4, poly([x - 6, y], [x + 6, y], [x + 6, y + 11], [x + 11, y + 11], [x + 11, y + 25], [x, y + 25], [x, y + 14], [x - 6, y + 14]))
  }
}
const clampTo = (value, most) => Math.max(-most, Math.min(most, value))
function drawShard(g) {
  const glass = poly([-10, -5], [2, -13], [12, 1], [-2, 13])
  shape(g, '#ffffff', NIGHT, 2, glass)
  shape(g, LIME, null, 0, poly([-8, -4], [2, -11], [1, 10]))
}
/// Lies over the stones of bridge.png: a little darker in the middle, so the swarm stands out, and dark with red beams at the sides.
function drawBridgeEdge(g) {
  const shade = g.createLinearGradient(-170, 0, 170, 0)
  for (const [stop, dark] of [[0, 'c8'], [0.12, '70'], [0.32, '30'], [0.68, '30'], [0.88, '70'], [1, 'c8']]) shade.addColorStop(stop, '#0f0d28' + dark)
  g.fillStyle = shade
  g.fillRect(-170, -16, 340, 32)
  for (const side of [-1, 1]) {
    g.fillStyle = '#2a1428'; g.fillRect(side < 0 ? -170 : 158, -16, 12, 32)
    g.fillStyle = '#7a2f42'; g.fillRect(side < 0 ? -168 : 160, -16, 8, 32)
    g.fillStyle = '#a8485a'; g.fillRect(side < 0 ? -162 : 160, -16, 2, 32)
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

function drawCloud(g) {
  for (const [x, y, wide, high] of [[-58, 8, 62, 17], [6, -4, 84, 24], [66, 10, 58, 15], [-10, 14, 118, 15]]) {
    g.save(); g.translate(x, y); g.scale(1, high / wide); halo(g, 0, 0, wide, '#ffffff', '6a'); g.restore()
  }
}

// MARK: Far away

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

/// Air: a blade of wind, seen from above. Its edge points ahead.
function drawGust(g) {
  const blade = (x, y, wide, thick) => q => { q.moveTo(x - wide, y + wide * 0.42); q.quadraticCurveTo(x, y - wide * 0.62, x + wide, y + wide * 0.42); q.quadraticCurveTo(x, y - wide * 0.62 + thick, x - wide, y + wide * 0.42) }
  shape(g, TINT.air + '44', null, 0, blade(0, 14, 84, 74))
  shape(g, DEEP.air, NIGHT, 3, blade(0, 0, 80, 40))
  shape(g, TINT.air, null, 0, blade(0, 0, 77, 31))
  shape(g, '#ffffff', null, 0, blade(0, -1, 70, 15))
  for (const x of [-46, -16, 18, 48]) shape(g, null, PALE.air + '99', 2.4, line([x, 12 + Math.abs(x) * 0.25], [x * 0.96, 34 + Math.abs(x) * 0.1]))
}
/// Fire: a ball of embers on its way down.
function drawEmber(g) {
  halo(g, 0, 2, 32, '#ff7a3a', 'aa')
  shape(g, '#d8322f', NIGHT, 3, q => { q.moveTo(-15, 4); q.quadraticCurveTo(-15, -12, -9, -24); q.quadraticCurveTo(-5, -17, -2, -18); q.quadraticCurveTo(0, -27, 5, -29); q.quadraticCurveTo(6, -20, 10, -17); q.quadraticCurveTo(17, -6, 15, 4); q.bezierCurveTo(13, 21, -13, 21, -15, 4) })
  shape(g, '#ff9440', null, 0, q => { q.moveTo(-10, 5); q.quadraticCurveTo(-9, -8, -1, -15); q.quadraticCurveTo(10, -6, 10, 5); q.bezierCurveTo(9, 16, -9, 16, -10, 5) })
  shape(g, '#fff0b8', null, 0, oval(0, 6, 5.5, 6))
}
/// Fire: ground that burns, with glowing cracks.
function drawScorch(g) {
  const random = noise(41), edge = Array.from({ length: 22 }, (_, i) => { const far = 50 + random() * 16; return [Math.cos(i / 22 * Math.PI * 2) * far, Math.sin(i / 22 * Math.PI * 2) * far] })
  halo(g, 0, 0, 70, '#ff6a2a', 'bb')
  shape(g, 'rgba(30,10,20,.72)', '#ff7a3a', 4, poly(...edge))
  for (let i = 0; i < 9; i++) {
    const turn = i / 9 * Math.PI * 2 + random() * 0.4, path = line([Math.cos(turn) * 8, Math.sin(turn) * 8], [Math.cos(turn + 0.25) * 26, Math.sin(turn + 0.25) * 26], [Math.cos(turn) * 48, Math.sin(turn) * 48])
    shape(g, null, '#ff8a3d', 5, path)
    shape(g, null, '#ffe39a', 1.8, path)
  }
}
/// Earth: a ring of blocks on the ground.
function drawWard(g) {
  for (let i = 0; i < 12; i++) {
    const from = i / 12 * Math.PI * 2 + 0.05, to = from + Math.PI / 6 - 0.1, block = (near, far, trim) => q => { q.arc(0, 0, far, from + trim, to - trim); q.arc(0, 0, near, to - trim, from + trim, true); q.closePath() }
    shape(g, i % 2 ? '#a27c4d' : '#8a6a45', NIGHT, 4, block(86, 110, 0))
    shape(g, i % 2 ? '#d7b076' : '#c39a62', null, 0, block(101, 108, 0.02))
    const turn = (from + to) / 2
    shape(g, null, TINT.earth, 3, line([Math.cos(turn) * 90, Math.sin(turn) * 90], [Math.cos(turn) * 98, Math.sin(turn) * 98]))
  }
  shape(g, null, TINT.earth + 'bb', 3, oval(0, 0, 80, 80))
}
/// Earth: a slab that breaks out of the bridge.
function drawSlab(g) {
  shape(g, '#8a6a45', NIGHT, 3, poly([-17, 26], [-14, -10], [-3, -27], [10, -16], [17, 26]))
  shape(g, '#c79f61', null, 0, poly([-13, 24], [-11, -9], [-3, -23], [0, -8], [-3, 24]))
  shape(g, null, TINT.earth, 2.4, line([4, -14], [8, -2], [4, 8], [9, 20]))
}
/// Lightning: what holds a struck foe.
function drawShackle(g) {
  for (const [color, wide] of [[TINT.lightning + '88', 7], ['#ffffff', 2.2]]) {
    shape(g, null, color, wide, line([-26, 2], [-17, -7], [-12, 3], [-2, -6], [4, 4], [13, -6], [17, 3], [26, -3]))
    shape(g, null, color, wide * 0.7, line([-18, 9], [-8, 12], [-3, 7], [8, 13], [18, 8]))
  }
}

const ART = {
  gust: [180, 110, 0.5, drawGust],
  ember: [64, 68, 0.5, drawEmber],
  scorch: [144, 144, 0.5, drawScorch],
  ward: [230, 230, 0.5, drawWard],
  slab: [44, 60, 0.92, drawSlab],
  shackle: [64, 36, 0.5, drawShackle],
  imp: [44, 42, 0.84, g => drawImp(g, false)],
  impcrooked: [44, 42, 0.84, g => drawImp(g, true)],
  brute: [116, 112, 0.9, drawBrute],
  hexer: [60, 74, 0.92, drawHexer],
  wall0: [330, 130, 0.75, g => drawWall(g, 0)],
  wall1: [330, 130, 0.75, g => drawWall(g, 1)],
  wall2: [330, 130, 0.75, g => drawWall(g, 2)],
  wallbroken: [330, 130, 0.75, g => drawWall(g, 3)],
  cord: [330, 36, 0.5, g => drawCord(g, false)],
  cordcut: [330, 36, 0.5, g => drawCord(g, true)],
  shrine: [240, 210, 0.86, g => drawShrine(g, false)],
  shrinefree: [240, 210, 0.86, g => drawShrine(g, true)],
  seal0: [330, 184, 0.94, g => drawSeal(g, 0)],
  seal1: [330, 184, 0.94, g => drawSeal(g, 1)],
  seal2: [330, 184, 0.94, g => drawSeal(g, 2)],
  sealbroken: [330, 184, 0.94, g => drawSeal(g, 3)],
  shard: [28, 30, 0.5, drawShard],
  bridgeedge: [340, 32, 0.5, drawBridgeEdge],
  post: [22, 62, 0.95, drawPost],
  lantern: [70, 70, 0.5, drawLantern],
  cloud: [260, 60, 0.5, drawCloud],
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
  ART['emblem-' + form] = [44, 44, 0.5, g => drawEmblem(g, form, 19, TINT[form])]
}
for (const skin of SKINS) for (const form of ['none', ...FORMS]) ART[`spirit-${skin}-${form}`] = [48, 48, 0.76, g => drawSpirit(g, skin, form)]
for (const aura of AURAS) ART['aura-' + aura] = [200, 200, 0.5, g => drawAura(g, aura)]

/// White shapes that light up for a moment when something is hit.
for (const name of ['imp', 'impcrooked', 'brute', 'hexer', 'wall0', 'wall1', 'wall2', 'seal0', 'seal1', 'seal2']) {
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
