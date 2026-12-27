// Plays the rules with simulated players that make mistakes, and fails when a cycle became too hard: node Tools/check-balance.js
// Run it after every change of the rules or their numbers. It says nothing about how the game feels in the hand.
const { Swarm, clamp } = require('../Web/src/rules.js')

// `react`: seconds until a danger is seen. The others are chances: to dodge it, to link in a crowd, to gather before spikes.
const PLAYERS = {
  still: null,
  beginner: { react: 0.7, dodge: 0.5, link: 0.35, gather: 0.4 },
  casual: { react: 0.45, dodge: 0.8, link: 0.7, gather: 0.75 }
}
// Runs that begin at this cycle: the least share that breaks the first seal, and the most spirits lost on average in the worst quarter of a second.
const LIMITS = {
  1: { still: [1, 10], beginner: [0.95, 8], casual: [0.95, 8] },
  2: { beginner: [0.85, 13], casual: [0.95, 12] },
  5: { beginner: [0.7, 17], casual: [0.9, 16] }
}
const GAMES = 20

function dice(seed) {
  return () => {
    seed = (seed + 0x6D2B79F5) >>> 0
    let t = Math.imul(seed ^ (seed >>> 15), seed | 1) >>> 0
    t = (t ^ (t + Math.imul(t ^ (t >>> 7), t | 61))) >>> 0
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296
  }
}

function player(skill, random) {
  const seen = new Map(), sides = new Map()
  let drift = 0, isLinking = false, gathers = null
  return swarm => {
    if (!skill) return { dx: 0, isHeld: false }
    if (swarm.time % 1 < 1 / 60) drift = (random() - 0.5) * 50
    const gate = swarm.gates.find(one => one.taken === 0)
    if (gate && !sides.has(gate)) sides.set(gate, random() < 0.5 ? -70 : 70)
    let goal = gate && gate.y - swarm.y < 240 ? sides.get(gate) : drift
    if (swarm.cords.some(cord => !cord.isCut && cord.y - swarm.y < swarm.radius + 110)) gathers ??= random() < skill.gather
    else gathers = null
    const near = swarm.enemies.filter(enemy => enemy.isAwake && swarm.isWithin(enemy, swarm.radius + 45)).length
    if (swarm.energy < 0.1 || (near < 2 && swarm.phase === 'path')) isLinking = false
    else if (swarm.energy > 0.8 && random() < skill.link / 40) isLinking = true
    for (const blast of swarm.blasts) {
      if (!seen.has(blast.id)) seen.set(blast.id, { at: swarm.time + skill.react * (0.7 + 0.6 * random()), dodges: random() < skill.dodge })
      const { at, dodges } = seen.get(blast.id)
      if (dodges && swarm.time > at && swarm.isWithin(blast, blast.radius + 30)) goal = blast.x > 0 ? blast.x - 95 : blast.x + 95
    }
    return { dx: clamp(goal - swarm.targetX, -6, 6), isHeld: Boolean(gathers) || isLinking }
  }
}

let isFine = true
for (const [cycle, limits] of Object.entries(LIMITS)) {
  for (const [name, [leastWon, mostLost]] of Object.entries(limits)) {
    let won = 0, lost = 0
    for (let game = 0; game < GAMES; game++) {
      const swarm = new Swarm(Number(cycle)), decide = player(PLAYERS[name], dice(game * 101 + 7)), falls = []
      swarm.seed = (swarm.seed + game * 977) >>> 0
      let worst = 0
      while (swarm.depth === 0 && swarm.phase !== 'lost' && swarm.time < 150) {
        const before = swarm.lost, { dx, isHeld } = decide(swarm)
        swarm.advance(dx, isHeld)
        falls.push(swarm.lost - before)
        if (falls.length > 15) falls.shift()
        worst = Math.max(worst, falls.reduce((sum, fall) => sum + fall, 0))
      }
      won += swarm.depth > 0 ? 1 / GAMES : 0
      lost += worst / GAMES
    }
    const isGood = won >= leastWon - 1e-9 && lost <= mostLost
    isFine &&= isGood
    console.log(`${isGood ? 'fine' : 'BAD '} cycle ${cycle}, ${name}: ${Math.round(won * 100)}% break the seal (at least ${leastWon * 100}%), worst moment -${lost.toFixed(1)} (at most -${mostLost})`)
  }
}
process.exitCode = isFine ? 0 : 1
