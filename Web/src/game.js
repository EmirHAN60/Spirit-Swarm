// Menus, saving and the pretend shop of the browser version. The iPhone version has the same screens in SwiftUI.
const lang = (navigator.language || 'en').startsWith('tr') ? 1 : 0
const text = (key, value) => (STRINGS[key]?.[lang] ?? key).replace(/%([%d@])/g, (_, kind) => kind === '%' ? '%' : value ?? '')

const ITEMS = {
  skin: [{ id: 'wisp' }, { id: 'leaf', essence: 500 }, { id: 'lantern', essence: 1200 }, { id: 'fox', gems: 300 }, { id: 'moon', gems: 500 }],
  aura: [{ id: 'mist' }, { id: 'petal', essence: 700 }, { id: 'rune', gems: 250 }, { id: 'star', gems: 400 }]
}
const PRODUCTS = [
  { id: 'foxfire', kind: 'bundle', price: '$4.99', skin: 'fox', aura: 'rune', gems: 300, noAds: true },
  { id: 'moonlit', kind: 'bundle', price: '$5.99', skin: 'moon', aura: 'star', gems: 700 },
  { id: 'noads', kind: 'noads', price: '$2.99', noAds: true },
  { id: 'gems300', kind: 'gems', price: '$1.99', gems: 300 },
  { id: 'gems800', kind: 'gems', price: '$3.99', gems: 800 },
  { id: 'gems2000', kind: 'gems', price: '$7.99', gems: 2000 }
]
const AD_RUNS = 2, AD_SECONDS = 180

const fresh = () => ({
  essence: 0, gems: 0, bought: [], owned: [], skin: 'wisp', aura: 'mist', levels: { start: 0, harvest: 0, link: 0 },
  best: {}, isSoundOn: true, hapticsOn: true, remind: false, wasAsked: false, hints: []
})
let save = fresh()
try { save = { ...save, ...JSON.parse(localStorage.getItem('spirit-swarm') || '{}') } } catch { /* A private window plays without saving. */ }
function store() { try { localStorage.setItem('spirit-swarm', JSON.stringify(save)) } catch { /* The same. */ } }

const $ = id => document.getElementById(id)
const frame = $('frame'), view = new View($('game')), sounds = new Sounds()
sounds.isOn = save.isSoundOn
let screen = 'menu', back = 'menu', swarm, stage = 1, result = null, hintUntil = 0, tab = 'skins', note = ''
let earned = 0, runsSinceAd = 0, lastAd = performance.now(), afterAsk = null, pilot = new Pilot(1)

const unlocked = () => 1 + Math.max(0, ...Object.keys(save.best).map(Number))
const hasNoAds = () => PRODUCTS.some(p => p.noAds && save.owned.includes(p.id))
const has = (slot, id) => { const item = ITEMS[slot].find(i => i.id === id); return !item.gems && !item.essence || save.bought.includes(slot + '.' + id) || PRODUCTS.some(p => save.owned.includes(p.id) && p[slot] === id) }
const stageName = number => text('stage.' + ((number - 1) % STAGES.length + 1))

// MARK: Runs

function newSwarm(number) {
  swarm = new Swarm(number, save.levels)
  view.skin = save.skin
  view.aura = save.aura
  view.reset()
  wait = 0
  hintUntil = 0
  clearMoments()
}
/// Words, signs and warnings of an earlier moment never come back with the next one. A hidden animation would start again when it is shown.
function clearMoments() {
  $('gift').textContent = ''
  for (const id of ['gift', 'hint']) $(id).classList.remove('seen')
  for (const id of ['count', 'space']) $(id).classList.remove('pop')
  $('danger').hidden = true
  $('seal').classList.remove('late', 'last')
}
function begin(number) {
  stage = number
  result = null
  earned = 0
  newSwarm(number)
  input.clear()
  show(null)
}
/// A broken seal pays at once, so nothing is lost when the app closes in the middle of a run.
function payForSeal() {
  const { number, stars, spirits, multiplier } = swarm.broken.at(-1)
  const essence = essenceFor(number, true, spirits, 1, !save.best[number], multiplier)
  save.best[number] = Math.max(stars, save.best[number] || 0)
  save.essence += essence
  earned += essence
  store()
}
function finish() {
  const essence = essenceFor(swarm.stage.number, false, swarm.count, swarm.share, false, swarm.multiplier)
  save.essence += essence
  store()
  runsSinceAd++
  result = { seals: swarm.broken.length, essence: earned + essence, isDoubled: false }
  show('result')
}
/// Between runs only: on the way to a later cycle or to the menu. Never before "Try again".
function between(then) {
  const isDue = !hasNoAds() && runsSinceAd >= AD_RUNS && (performance.now() - lastAd) / 1000 >= AD_SECONDS
  if (!isDue) return then()
  pretendAd(2, false, then)
}
/// After the first freed shrine the game asks once whether it may remind.
function askFirst(then) {
  if (!result?.seals || save.wasAsked) return then()
  afterAsk = then
  show('remind')
}
function pretendAd(seconds, canLeave, done) {
  const box = $('ad')
  box.hidden = false
  let left = seconds
  const tell = () => { $('ad-text').textContent = left > 0 ? `${text('ad.test')} · ${left}` : text('ad.test'); $('ad-close').disabled = !canLeave && left > 0 }
  tell()
  const timer = setInterval(() => { left--; if (left <= 0) clearInterval(timer); tell() }, 1000)
  $('ad-close').onclick = () => { clearInterval(timer); box.hidden = true; runsSinceAd = 0; lastAd = performance.now(); done(left <= 0) }
}

/// A sign shows how to move the finger. Each one appears once and fades quickly.
const HAND = '<path d="M27 58V31a4 4 0 0 1 8 0v14l11 2.5a6 6 0 0 1 4.600 6.500l-1.800 12a6 6 0 0 1-6 5H31a7 7 0 0 1-5.500-2.700L16 57a3.800 3.800 0 0 1 5.700-5z" fill="#f4efd9" stroke="#0b0820" stroke-width="2.500"/>'
const SIGNS = {
  drag: `<path class="ink" d="M8 20h48M15 12l-8 8 8 8M49 12l8 8-8 8"/><g class="sway">${HAND}</g>`,
  hold: `<circle class="ink ring in" cx="31" cy="30" r="22"/><circle class="ink" cx="31" cy="30" r="9"/>${HAND}`,
  release: `<circle class="ink ring out" cx="31" cy="30" r="22"/><g class="rise">${HAND}</g>`
}
const HINTS = { start: 'drag', cords: 'hold', souls: 'release', brute: 'drag', hexer: 'drag', seal: 'hold', strike: 'drag' }
function findHint() {
  if (swarm.phase === 'ritual') return swarm.blasts.length ? 'strike' : swarm.y > swarm.sealY - 110 && swarm.energy > 0.5 ? 'seal' : ''
  const ahead = (list, far) => list.some(one => one.y > swarm.y && one.y - swarm.y < far)
  if (swarm.y < 240 && !swarm.depth) return 'start'
  if (ahead(swarm.cords.filter(cord => !cord.isCut), 230)) return 'cords'
  if (swarm.blasts.length) return swarm.enemies.some(e => e.id === swarm.blasts[0].by && e.kind === 'brute') ? 'brute' : 'hexer'
  if (swarm.souls.length > 4 && swarm.isHeld) return 'souls'
  return ''
}
function showHint() {
  const now = findHint()
  if (!now || save.hints.includes(now) || performance.now() < hintUntil) return
  save.hints.push(now)
  store()
  hintUntil = performance.now() + 2600
  const box = $('hint')
  box.innerHTML = `<svg viewBox="0 0 64 74" role="img" aria-label="${text('hint.' + now)}">${SIGNS[HINTS[now]]}</svg>`
  box.classList.remove('seen'); void box.offsetWidth; box.classList.add('seen')
}

// MARK: Screens

const button = (label, action, kind = '', extra = '') => `<button class="${kind}" data-do="${action}" ${extra}>${label}</button>`
const money = () => `<div class="money"><span class="essence">${save.essence}<small>${text('essence')}</small></span><span class="gems">${save.gems}<small>${text('gems')}</small></span></div>`
const stars = count => `<div class="stars" role="img" aria-label="${text('stars', count)}">${[1, 2, 3].map(i => `<i class="${i <= count ? 'lit' : ''}"></i>`).join('')}</div>`
const heading = title => `<header>${button(text('back'), 'back', 'quiet')}<h2>${title}</h2></header>${money()}`

/// What exactly ended the run.
const ending = () => swarm.reason === 'late' ? text('late.how', 100 - sealBroken()) : swarm.y >= swarm.arena ? text('lost.seal', 100 - sealBroken()) : text('lost.path', Math.floor(swarm.way * 100))
const group = () => `<img class="group" src="${SPRITES['spirit-group']}" alt="">`
const SCREENS = {
  menu() {
    const cycle = Math.floor((stage - 1) / STAGES.length)
    return `${money()}<div class="title"><h1>${text('title')}</h1><p>${text('subtitle')}</p></div><div class="sheet low">
      <div class="pick">${button('‹', 'previous', 'round', `aria-label="${text('stage.previous')}" ${stage <= 1 ? 'disabled' : ''}`)}
      <div><b>${text('stage', stage)}</b><span>${stageName(stage)}${cycle ? ' · ' + text('corruption', cycle) : ''}</span>${stars(save.best[stage] || 0)}</div>
      ${button('›', 'following', 'round', `aria-label="${text('stage.next')}" ${stage >= unlocked() ? 'disabled' : ''}`)}</div>
      ${button(text('play'), 'play', 'main')}
      <div class="row">${button(text('upgrades'), 'upgrades')}${button(text('shop'), 'shop')}${button(text('settings'), 'settings')}</div></div>`
  },
  pause: () => `<div class="sheet"><h2>${text('paused')}</h2>${button(text('resume'), 'resume', 'main')}${button(text('restart'), 'again')}${button(text('settings'), 'settings')}${button(text('menu'), 'leave')}</div>`,
  revive: () => `<div class="sheet"><h2>${text(swarm.reason)}</h2><p>${ending()}</p>${group()}<p><b>${text('revive.title')}</b><br>${text(swarm.count > 0 ? 'revive.late' : 'revive.how')}</p>${button(text('revive.yes'), 'revive', 'main')}${button(text('revive.no'), 'end')}</div>`,
  result() {
    const rows = [['cycle.reached', swarm.stage.number], ['seals', result.seals], ['multiplier', '×' + swarm.multiplier], ['spirits.most', swarm.peak], ['harvested', swarm.harvested]]
    return `<div class="sheet"><h2>${text(swarm.reason)}</h2><p>${ending()}</p>
      <dl>${rows.map(([key, value]) => `<dt>${text(key)}</dt><dd>${value}</dd>`).join('')}</dl>
      <p class="essence big">${text('essence.earned', result.essence * (result.isDoubled ? 2 : 1))}</p>
      ${result.isDoubled ? `<p>${text('essence.doubled')}</p>` : button(text('essence.double'), 'double')}
      ${button(text('again'), 'again', 'main')}${result.seals ? button(text('next', swarm.stage.number), 'next') : ''}
      ${button(text('menu'), 'leave')}</div>`
  },
  upgrades() {
    const rows = Object.entries(UPGRADES).map(([id, upgrade]) => {
      const level = save.levels[id], isFull = level >= upgrade.levels, cost = upgradeCost(id, level)
      return `<li><div><b>${text('upgrade.' + id)}</b><span>${text('upgrade.' + id + '.how')}</span><span>${text('level', level)}</span></div>
        ${button(isFull ? text('full') : cost, 'raise:' + id, 'pay', isFull || save.essence < cost ? 'disabled' : '')}</li>`
    })
    return `<div class="sheet tall">${heading(text('upgrades'))}<ul>${rows.join('')}</ul></div>`
  },
  shop() {
    const tabs = ['skins', 'auras', 'bundles', 'gems'].map(id => button(text('tab.' + id), 'tab:' + id, tab === id ? 'chosen' : '', `aria-pressed="${tab === id}"`))
    let rows
    if (tab === 'skins' || tab === 'auras') {
      const slot = tab.slice(0, -1)
      rows = ITEMS[slot].map(item => {
        const isWorn = save[slot] === item.id, mine = has(slot, item.id)
        const label = isWorn ? text('worn') : mine ? text('wear') : `${item.gems || item.essence}<small>${text(item.gems ? 'gems' : 'essence')}</small>`
        return `<li><canvas data-art="${slot}:${item.id}" width="96" height="96"></canvas><div><b>${text(slot + '.' + item.id)}</b></div>${button(label, `take:${slot}:${item.id}`, mine ? '' : item.gems ? 'pay gems' : 'pay', isWorn ? 'disabled' : '')}</li>`
      })
      rows.push(`<li class="note">${text('looks.only')}</li>`)
    } else {
      rows = PRODUCTS.filter(p => (p.kind === 'gems') === (tab === 'gems')).map(p => {
        const mine = save.owned.includes(p.id) || p.kind === 'noads' && hasNoAds()
        return `<li><div><b>${p.kind === 'gems' ? text('gems.pack', p.gems) : text('product.' + p.id)}</b>${p.kind === 'gems' ? '' : `<span>${text(`product.${p.id}.how`)}</span>`}</div>${button(mine ? text('owned') : p.price, 'buy:' + p.id, 'pay gems', mine ? 'disabled' : '')}</li>`
      })
      rows.push(`<li class="note">${button(text('restore'), 'restore')}</li><li class="note">${text('store.test')}</li>`)
    }
    return `<div class="sheet tall">${heading(text('shop'))}<nav>${tabs.join('')}</nav><p class="say" role="status">${note}</p><ul>${rows.join('')}</ul></div>`
  },
  settings() {
    const line = (key, isOn) => `<li><div><b>${text(key)}</b></div>${button(text(isOn ? 'on' : 'off'), 'switch:' + key, isOn ? 'chosen' : '', `role="switch" aria-checked="${isOn}" aria-label="${text(key)}"`)}</li>`
    return `<div class="sheet"><header>${button(text('back'), 'back', 'quiet')}<h2>${text('settings')}</h2></header><ul>${line('sound', save.isSoundOn)}${line('haptics', save.hapticsOn)}${line('reminders', save.remind)}</ul>${button(text('restore'), 'restore')}<p class="say" role="status">${note}</p></div>`
  },
  remind: () => `<div class="sheet"><h2>${text('remind.title')}</h2><p>${text('remind.how')}</p>${button(text('remind.yes'), 'remind:1', 'main')}${button(text('remind.no'), 'remind:0')}</div>`
}

function show(name) {
  screen = name
  const box = $('screen')
  box.hidden = !name
  box.className = name || ''
  $('hud').hidden = !!name && name !== 'pause' && name !== 'revive'
  if ($('hud').hidden) clearMoments()
  if (!name) return
  const list = box.querySelector('ul'), scroll = list?.scrollTop ?? 0
  box.innerHTML = SCREENS[name]()
  if (box.querySelector('ul')) box.querySelector('ul').scrollTop = scroll
  for (const canvas of box.querySelectorAll('canvas[data-art]')) {
    const [slot, id] = canvas.dataset.art.split(':')
    canvas.getContext('2d').drawImage(slot === 'skin' ? paint(`spirit-${id}-air`, 2) : tint('aura-' + id, TINT.air, 2), 0, 0, 96, 96)
  }
}
function open(name) { if (screen !== 'shop' && screen !== 'upgrades' && screen !== 'settings') back = screen; note = ''; show(name) }

const ACTIONS = {
  previous() { stage--; newSwarm(stage); show('menu') },
  following() { stage++; newSwarm(stage); show('menu') },
  play: () => begin(stage),
  again: () => begin(stage),
  next: () => askFirst(() => between(() => begin(swarm.stage.number))),
  leave: () => askFirst(() => between(() => { result = null; newSwarm(stage); show('menu') })),
  resume: () => { input.clear(); show(null) },
  upgrades: () => open('upgrades'),
  shop: () => open('shop'),
  settings: () => open('settings'),
  back() { if (back === 'menu') newSwarm(stage); show(back) },
  revive: () => pretendAd(4, true, isEarned => { if (!isEarned) return finish(); swarm.revive(); wait = 0; clearMoments(); input.clear(); show(null) }),
  end: () => finish(),
  double: () => pretendAd(4, true, isEarned => { if (isEarned && !result.isDoubled) { result.isDoubled = true; save.essence += result.essence; store() } show('result') }),
  raise(id) {
    const cost = upgradeCost(id, save.levels[id])
    if (save.essence < cost || save.levels[id] >= UPGRADES[id].levels) return
    save.essence -= cost
    save.levels = { ...save.levels, [id]: save.levels[id] + 1 }
    store(); sounds.play('buy'); show('upgrades')
  },
  tab(id) { tab = id; note = ''; show('shop') },
  take(slot, id) {
    const item = ITEMS[slot].find(one => one.id === id)
    note = ''
    if (!has(slot, id)) {
      const purse = item.gems ? 'gems' : 'essence'
      if (save[purse] < item[purse]) { note = text('missing'); return show('shop') }
      save[purse] -= item[purse]
      save.bought.push(slot + '.' + id)
      sounds.play('buy')
    }
    save[slot] = id
    store(); show('shop')
  },
  buy(id) {
    const product = PRODUCTS.find(p => p.id === id)
    if (product.kind !== 'gems') save.owned.push(id)
    save.gems += product.gems || 0
    if (product.skin) { save.skin = product.skin; save.aura = product.aura }
    note = ''
    store(); sounds.play('buy'); show('shop')
  },
  restore() { note = text(save.owned.length ? 'restore.done' : 'restore.none'); show(screen) },
  switch(key) {
    if (key === 'sound') sounds.isOn = save.isSoundOn = !save.isSoundOn
    if (key === 'haptics') save.hapticsOn = !save.hapticsOn
    if (key === 'reminders') { save.remind = !save.remind; save.wasAsked = true }
    store(); show('settings')
  },
  remind(isYes) { save.remind = isYes === '1'; save.wasAsked = true; store(); const next = afterAsk; afterAsk = null; next() }
}
frame.addEventListener('click', event => {
  const target = event.target.closest('[data-do]')
  if (!target || target.disabled) return
  sounds.wake()
  sounds.play('press')
  const [name, ...values] = target.dataset.do.split(':')
  ACTIONS[name](...values)
})
$('pause').onclick = () => { if (!screen) show('pause') }

// MARK: One thumb

const input = {
  id: null, x: 0, dx: 0, keys: new Set(),
  clear() { this.id = null; this.dx = 0 },
  take() {
    const { dx, keys } = this, unit = view.camera.unit * 0.8, speed = 5
    this.dx = 0
    const side = (keys.has('ArrowRight') || keys.has('KeyD')) - (keys.has('ArrowLeft') || keys.has('KeyA'))
    return { dx: dx / unit + side * speed, isHeld: this.id !== null || keys.has('Space') }
  }
}
view.canvas.addEventListener('pointerdown', event => {
  sounds.wake()
  if (screen || input.id !== null) return
  input.id = event.pointerId
  input.x = event.clientX
  try { view.canvas.setPointerCapture(event.pointerId) } catch { /* The pointer is already gone. */ }
})
view.canvas.addEventListener('pointermove', event => {
  if (event.pointerId !== input.id) return
  input.dx += event.clientX - input.x
  input.x = event.clientX
})
for (const kind of ['pointerup', 'pointercancel', 'lostpointercapture']) view.canvas.addEventListener(kind, event => { if (event.pointerId === input.id) input.id = null })
addEventListener('keydown', event => {
  if (event.target.closest?.('button') && event.code === 'Space') return
  input.keys.add(event.code)
  if (event.code === 'Escape') screen ? screen === 'pause' && ACTIONS.resume() : show('pause')
  if (!screen && (event.code.startsWith('Arrow') || event.code === 'Space')) event.preventDefault()
})
addEventListener('keyup', event => input.keys.delete(event.code))
addEventListener('blur', () => { input.keys.clear(); input.clear() })
document.addEventListener('visibilitychange', () => { if (document.hidden && !screen) show('pause') })

// MARK: The clock

function fit() {
  const box = frame.getBoundingClientRect(), edge = getComputedStyle($('hud'))
  view.fit(box.width, box.height, Math.min(2, devicePixelRatio || 1), parseFloat(edge.paddingTop) || 0, parseFloat(edge.paddingBottom) || 0)
}
addEventListener('resize', fit)

/// The loudest moments of a frame. `Sounds` plays only the first few of them.
const LOUD = ['won', 'late', 'lost', 'crack', 'alarm', 'ritual', 'wall', 'shift', ...FORMS, 'blast', 'burst', 'pulse', 'tick', 'zap', 'gust', 'cut', 'link', 'warn', 'tear', 'fell', 'kill', 'clank', 'born', 'soul', 'fade', 'hit']
const heard = new Set()
function hum() {
  for (const event of swarm.events) {
    if (event.kind === 'clash') heard.add('clank')
    else if (event.kind === 'hit') heard.add(event.on === 'imp' || event.on === 'hexer' ? 'hit' : 'clank')
    else heard.add(event.kind === 'kill' && event.enemy === 'brute' ? 'fell' : event.kind)
    if (event.kind === 'shift') heard.add(event.form)
  }
  // Every one of the last seconds is heard, the last three louder and felt too.
  if (swarm.phase === 'ritual' && isLate() && swarm.timeLeft > 0 && Math.ceil(swarm.timeLeft) !== Math.ceil(swarm.timeLeft + CONFIG.step)) {
    heard.add(isLast() ? 'alarm' : 'tick')
    if (save.hapticsOn && navigator.vibrate) navigator.vibrate(isLast() ? [30, 50, 30] : 10)
  }
  if (save.hapticsOn && navigator.vibrate && swarm.events.some(e => ['blast', 'shift', 'crack', 'won'].includes(e.kind))) navigator.vibrate(18)
}
function playHeard() {
  if (heard.size) sounds.playSome(LOUD.filter(kind => heard.has(kind)))
  heard.clear()
}
/// The last seconds are red and tick.
const isLate = () => swarm.timeLeft <= CONFIG.ritual.late
const isLast = () => swarm.timeLeft <= 3
const sealBroken = () => Math.min(99, Math.floor(100 * (1 - swarm.shrine.hp / swarm.shrine.maxHp)))
function updateHud() {
  const isRitual = swarm.y >= swarm.arena
  $('seal').hidden = !isRitual || screen === 'menu'
  $('path').hidden = isRitual
  if (isRitual) {
    $('strength').style.width = `${swarm.shrine.hp / swarm.shrine.maxHp * 100}%`
    $('clock').textContent = Math.ceil(swarm.timeLeft)
    $('seal').classList.toggle('late', isLate() && swarm.y >= swarm.arena)
  }
  const danger = $('danger'), isDanger = swarm.phase === 'ritual' && isLate() && screen !== 'menu'
  danger.hidden = !isDanger
  $('gift').classList.toggle('quiet', isDanger)
  $('seal').classList.toggle('last', isDanger && isLast())
  danger.classList.toggle('last', isLast())
  // The edge of the screen lights up red with every second.
  if (isDanger) danger.style.opacity = view.isCalm ? 0.5 : (isLast() ? 1 : 0.6) * (0.2 + 0.8 * (swarm.timeLeft % 1))
  const set = (id, value) => { if ($(id).textContent !== String(value)) $(id).textContent = value }
  set('count', swarm.count)
  set('space', swarm.multiplier > 1 ? '×' + swarm.multiplier : '')
  // One dot for each level. The color and the shape of the swarm tell the form.
  set('form', '●'.repeat(swarm.level))
  $('hud').style.setProperty('--tint', TINT[swarm.form || 'none'])
  $('way').style.width = `${swarm.way * 100}%`
  $('energy').style.width = `${swarm.energy * 100}%`
  $('link').classList.toggle('lit', swarm.isLinked)
  // The bar is there only while the link matters: it is in use, it fills up again, or spikes are close.
  const needsLink = swarm.isLinked || swarm.energy < 0.98 || swarm.phase === 'ritual' || swarm.cords.some(cord => !cord.isCut && cord.y > swarm.y && cord.y - swarm.y < 300)
  $('link').classList.toggle('quiet', !needsLink)
  if (!screen) showHint()
}
function sayBriefly(words) {
  const box = $('gift')
  box.textContent = words
  box.classList.remove('seen'); void box.offsetWidth; box.classList.add('seen')
}
const told = new Set()
function tick() {
  if (screen === 'menu') {
    // Behind the menu the swarm walks by itself.
    const move = pilot.decide(swarm)
    swarm.advance(move.dx, move.isHeld)
    view.note(swarm.events, swarm)
    if (swarm.phase === 'ritual') newSwarm(stage)
    return
  }
  if (screen) return
  const move = input.take()
  swarm.advance(move.dx, move.isHeld)
  view.note(swarm.events, swarm)
  hum()
  if (swarm.events.some(event => event.kind === 'shift')) {
    const count = $('count')
    count.classList.remove('pop'); void count.offsetWidth; count.classList.add('pop')
    // The words come once for each form, then only the effect speaks.
    if (!told.has(swarm.form)) { told.add(swarm.form); sayBriefly(text(`form.${swarm.form}.how`)) }
  }
  if (swarm.events.some(event => event.kind === 'won')) {
    payForSeal()
    sayBriefly(`${text('stage', swarm.stage.number)} · ${stageName(swarm.stage.number)}`)
    const space = $('space')
    space.classList.remove('pop'); void space.offsetWidth; space.classList.add('pop')
  }
  if (swarm.events.some(event => event.kind === 'ritual')) sayBriefly(text('ritual'))
  if (swarm.phase === 'lost') {
    wait = 1.1
    sayBriefly(text(swarm.reason))
  }
}
let before = performance.now(), spare = 0, wait = 0
function loop(now) {
  const dt = Math.min(0.1, (now - before) / 1000)
  before = now
  spare += dt
  let steps = 0
  while (spare >= CONFIG.step) {
    spare -= CONFIG.step
    if (steps++ < 6 && wait <= 0 && !(view.stop > 0)) tick()
  }
  if (wait > 0 && !screen) {
    wait -= dt
    if (wait <= 0) swarm.wasRevived ? finish() : show('revive')
  }
  view.stop = Math.max(0, (view.stop ?? 0) - dt)
  playHeard()
  view.draw(swarm, view.stop > 0 ? dt * 0.2 : screen && screen !== 'menu' && screen !== 'result' ? 0 : dt)
  updateHud()
  requestAnimationFrame(loop)
}
document.documentElement.lang = lang ? 'tr' : 'en'
for (const element of document.querySelectorAll('[data-text]')) element.textContent = text(element.dataset.text)
$('pause').setAttribute('aria-label', text('pause'))
// A run starts at the first cycle, unless the player picks a later one.
stage = 1
newSwarm(stage)
fit()
show('menu')
requestAnimationFrame(loop)
