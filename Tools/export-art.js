// Saves the pictures of Web/src/art.js for the iPhone version. Needs Node.js with Playwright: node Tools/export-art.js
const { chromium } = require('playwright')
const fs = require('fs')
const path = require('path')
const zlib = require('zlib')
const root = path.join(__dirname, '..'), assets = path.join(root, 'Resources/Assets.xcassets')
const read = name => fs.readFileSync(path.join(root, 'Web/src', name), 'utf8')
const json = (file, value) => { fs.mkdirSync(path.dirname(file), { recursive: true }); fs.writeFileSync(file, JSON.stringify(value, null, 2) + '\n') }
const info = { author: 'xcode', version: 1 }

function icon() {
  const canvas = document.createElement('canvas')
  canvas.width = canvas.height = 1024
  const g = canvas.getContext('2d')
  const sky = g.createLinearGradient(0, 0, 0, 1024)
  sky.addColorStop(0, '#3a2d6b'); sky.addColorStop(1, '#b0647f')
  g.fillStyle = sky
  g.fillRect(0, 0, 1024, 1024)
  g.drawImage(paint('glow', 12), -70, -40, 1164, 1164)
  g.fillStyle = '#2a2060b0'
  g.fillRect(0, 0, 1024, 1024)
  g.drawImage(tint('aura-star', TINT.air, 6), 62, 470, 900, 500)
  for (const [form, x, y, size] of [['lightning', 512, 330, 560], ['fire', 270, 480, 600], ['earth', 754, 480, 600], ['air', 512, 640, 820]]) {
    g.save()
    g.translate(x, y)
    g.scale(size / 48, size / 48)
    drawSpirit(g, 'wisp', form)
    g.restore()
  }
  // Red, green and blue only: the App Store refuses an icon with transparency.
  const from = g.getImageData(0, 0, 1024, 1024).data
  let lines = ''
  for (let y = 0; y < 1024; y++) {
    lines += '\0'
    for (let x = 0; x < 1024; x++) for (let part = 0; part < 3; part++) lines += String.fromCharCode(from[(y * 1024 + x) * 4 + part])
  }
  return btoa(lines)
}

/// A PNG file from its uncompressed lines.
function png(lines, size) {
  const chunk = (kind, data) => {
    const body = Buffer.concat([Buffer.from(kind), data]), length = Buffer.alloc(4), sum = Buffer.alloc(4)
    length.writeUInt32BE(data.length)
    sum.writeUInt32BE(zlib.crc32(body))
    return Buffer.concat([length, body, sum])
  }
  const head = Buffer.alloc(13)
  head.writeUInt32BE(size, 0)
  head.writeUInt32BE(size, 4)
  head.set([8, 2, 0, 0, 0], 8)
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', head), chunk('IDAT', zlib.deflateSync(lines, { level: 9 })), chunk('IEND', Buffer.alloc(0))])
}

(async () => {
  const browser = await chromium.launch(), page = await browser.newPage()
  await page.addScriptTag({ content: 'const BRIDGE = "";' + 'const BACKDROP = {}, GATES = {}, SPRITES = {};' + read('rules.js') + read('art.js') + read('view.js') + icon.toString() })
  const names = await page.evaluate(() => Object.keys(ART)), painted = await page.evaluate(() => Object.keys(PAINTED).flatMap(name => [name, 'white-' + name]))
  // bridge.png and the backdrop pictures come from EmirHAN's own paintings. They lie beside the atlas and stay as they are.
  const atlas = path.join(assets, 'Game.spriteatlas')
  // Four gates and the sprites of the sheet come from EmirHAN's paintings too (Tools/cut-gates.py, Tools/cut-sprites.py). They share the atlas, so they are kept.
  for (const old of fs.readdirSync(atlas)) if (!painted.includes(old.replace('.imageset', ''))) fs.rmSync(path.join(atlas, old), { recursive: true })
  json(path.join(assets, 'Contents.json'), { info })
  json(path.join(atlas, 'Contents.json'), { info })
  const save = (file, url) => { fs.mkdirSync(path.dirname(file), { recursive: true }); fs.writeFileSync(file, Buffer.from(url.split(',')[1], 'base64')) }
  for (const name of names.filter(one => !painted.includes(one))) {
    const folder = path.join(atlas, name + '.imageset')
    save(path.join(folder, name + '.png'), await page.evaluate(one => paint(one, 3).toDataURL('image/png'), name))
    json(path.join(folder, 'Contents.json'), { images: [{ filename: name + '.png', idiom: 'universal', scale: '3x' }], info })
  }
  const place = path.join(assets, 'AppIcon.appiconset')
  fs.mkdirSync(place, { recursive: true })
  fs.writeFileSync(path.join(place, 'AppIcon.png'), png(Buffer.from(await page.evaluate(() => icon()), 'base64'), 1024))
  json(path.join(place, 'Contents.json'), { images: [{ filename: 'AppIcon.png', idiom: 'universal', platform: 'ios', size: '1024x1024' }], info })
  const components = { alpha: '1.000', red: '0x2A', green: '0x28', blue: '0x53' }
  json(path.join(assets, 'LaunchBackground.colorset/Contents.json'), { colors: [{ color: { 'color-space': 'srgb', components }, idiom: 'universal' }], info })
  console.log(names.length + ' pictures')
  await browser.close()
})()
