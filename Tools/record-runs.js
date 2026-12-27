// Plays the browser rules and saves checkpoints. Tests/RecordedRunTests.swift must reach the same ones in Swift.
const fs = require('fs')
const path = require('path')
const { Swarm, Pilot } = require('../Web/src/rules.js')

const runs = []
const cases = [1, 2, 3, 4, 5, 6, 7, 10].flatMap(stage => [[stage, 0], [stage, 3]])
for (const [stage, level] of cases) {
  const swarm = new Swarm(stage, { start: level, harvest: level, link: level }), pilot = new Pilot(1), points = []
  let step = 0
  const note = () => points.push({
    step, phase: swarm.phase, count: swarm.count, x: swarm.x, y: swarm.y, energy: swarm.energy, form: swarm.form ?? '', level: swarm.level,
    enemies: swarm.enemies.length, harvested: swarm.harvested, lost: swarm.lost, shrine: swarm.shrine.hp,
    cycle: swarm.stage.number, multiplier: swarm.multiplier
  })
  // Two runs break four seals and see everything that changes from cycle to cycle. The others are short, for slow Macs.
  const seals = level === 0 && (stage === 1 || stage === 4) ? 4 : 1
  while (swarm.depth < seals && step < 60 * 300) {
    const move = pilot.decide(swarm)
    swarm.advance(move.dx, move.isHeld)
    step++
    if (step % 300 === 0) note()
    if (swarm.phase === 'lost') {
      note()
      if (swarm.wasRevived) break
      swarm.revive()
    }
  }
  note()
  runs.push({ stage, level, points })
}
fs.writeFileSync(path.join(__dirname, '../Tests/recorded-runs.json'), JSON.stringify(runs) + '\n')
console.log(runs.map(run => `${run.stage}/${run.level} ${run.points.at(-1).phase} cycle ${run.points.at(-1).cycle} ${run.points.at(-1).count}`).join(', '))
