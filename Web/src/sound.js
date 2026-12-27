// Some sounds are recordings (FILES), the others are computed. Sources/Audio/SoundRecipe.swift holds the same recipes.
// A sound: loudness, how hard it is driven, its layers.
// A layer: wave, pitch from, pitch to, delay, seconds, decay, level. For noise the pitch is its brightness, for hiss how much of the deep part is left out.
const SOUNDS = {
  hit: [0.09, 2.2, [['hiss', 0.55, 0.8, 0, 0.035, 0.008, 1], ['triangle', 760, 240, 0, 0.055, 0.016, 0.9], ['sine', 210, 90, 0, 0.05, 0.02, 0.6]]],
  clank: [0.12, 2.4, [['hiss', 0.4, 0.7, 0, 0.03, 0.007, 1], ['triangle', 1340, 1290, 0, 0.12, 0.03, 0.5], ['triangle', 2170, 2110, 0, 0.09, 0.02, 0.35], ['sine', 170, 70, 0, 0.09, 0.03, 1]]],
  kill: [0.14, 2, [['hiss', 0.3, 0.6, 0, 0.05, 0.014, 0.8], ['triangle', 420, 80, 0, 0.15, 0.04, 1], ['noise', 0.6, 0.1, 0.02, 0.12, 0.035, 0.7]]],
  fell: [0.34, 2.6, [['hiss', 0.3, 0.6, 0, 0.06, 0.015, 0.8], ['sine', 150, 38, 0, 0.5, 0.15, 1.2], ['triangle', 620, 590, 0, 0.3, 0.07, 0.35], ['noise', 0.5, 0.05, 0.05, 0.4, 0.1, 0.8]]],
  soul: [0.09, 1, [['sine', 1046.5, 1318.51, 0, 0.13, 0.05, 1], ['sine', 2637, 2637, 0.03, 0.08, 0.025, 0.25]]],
  born: [0.11, 1, [['sine', 783.99, 1174.66, 0, 0.16, 0.06, 1], ['sine', 1567.98, 1567.98, 0.05, 0.14, 0.04, 0.4]]],
  fade: [0.08, 1, [['sine', 420, 180, 0, 0.18, 0.07, 1]]],
  shift: [0.28, 1.8, [['sine', 120, 52, 0, 0.22, 0.07, 1.1], ['hiss', 0.2, 0.7, 0, 0.05, 0.014, 0.7], ['triangle', 392, 784, 0.02, 0.32, 0.13, 0.6], ['sine', 587.33, 1174.66, 0.07, 0.38, 0.14, 0.6]]],
  air: [0.16, 1, [['noise', 0.08, 0.75, 0, 0.32, 0.18, 1], ['hiss', 0.7, 0.3, 0.08, 0.3, 0.09, 0.5]]],
  fire: [0.2, 2.2, [['noise', 0.5, 0.06, 0, 0.45, 0.14, 1], ['hiss', 0.3, 0.5, 0.05, 0.05, 0.012, 0.8], ['hiss', 0.3, 0.5, 0.14, 0.04, 0.01, 0.6], ['hiss', 0.3, 0.5, 0.19, 0.04, 0.01, 0.5]]],
  earth: [0.3, 2.6, [['sine', 95, 36, 0, 0.4, 0.12, 1.2], ['noise', 0.3, 0.04, 0, 0.3, 0.07, 0.9], ['triangle', 210, 120, 0.09, 0.12, 0.03, 0.5]]],
  lightning: [0.17, 2.8, [['hiss', 0.15, 0.8, 0, 0.09, 0.03, 1], ['triangle', 2400, 300, 0, 0.14, 0.05, 0.7], ['hiss', 0.4, 0.8, 0.11, 0.06, 0.015, 0.7]]],
  gust: [0.12, 1.2, [['hiss', 0.75, 0.35, 0, 0.2, 0.07, 1], ['noise', 0.1, 0.6, 0, 0.22, 0.09, 0.7], ['sine', 880, 1320, 0, 0.12, 0.04, 0.25]]],
  burst: [0.24, 2.4, [['hiss', 0.3, 0.6, 0, 0.05, 0.012, 0.8], ['sine', 190, 48, 0, 0.32, 0.09, 1.2], ['noise', 0.55, 0.06, 0, 0.36, 0.1, 1], ['hiss', 0.3, 0.5, 0.12, 0.04, 0.01, 0.5]]],
  pulse: [0.27, 2.6, [['sine', 110, 40, 0, 0.36, 0.11, 1.3], ['noise', 0.25, 0.04, 0, 0.24, 0.06, 0.9], ['triangle', 240, 130, 0.06, 0.08, 0.02, 0.5], ['triangle', 190, 110, 0.12, 0.08, 0.02, 0.4]]],
  zap: [0.15, 2.8, [['hiss', 0.15, 0.85, 0, 0.07, 0.02, 1], ['triangle', 3000, 420, 0, 0.1, 0.035, 0.8], ['hiss', 0.4, 0.8, 0.06, 0.04, 0.01, 0.6], ['triangle', 2200, 500, 0.06, 0.07, 0.02, 0.4]]],
  link: [0.17, 1.6, [['triangle', 196, 392, 0, 0.3, 0.14, 1], ['sine', 1174.66, 1567.98, 0.05, 0.25, 0.08, 0.5], ['hiss', 0.7, 0.4, 0, 0.12, 0.03, 0.4]]],
  cut: [0.22, 2, [['hiss', 0.5, 0.9, 0, 0.09, 0.022, 1], ['triangle', 1100, 200, 0, 0.15, 0.04, 0.8], ['sine', 140, 60, 0.02, 0.12, 0.04, 0.8]]],
  tear: [0.2, 1.6, [['noise', 0.4, 0.05, 0, 0.25, 0.08, 1], ['triangle', 160, 70, 0, 0.25, 0.09, 0.8]]],
  warn: [0.09, 1, [['sine', 233.08, 311.13, 0, 0.3, 0.15, 1], ['sine', 246.94, 329.63, 0, 0.3, 0.15, 0.6]]],
  blast: [0.32, 2.6, [['hiss', 0.25, 0.5, 0, 0.05, 0.012, 0.8], ['sine', 150, 36, 0, 0.5, 0.14, 1.2], ['noise', 0.5, 0.04, 0, 0.4, 0.09, 0.9]]],
  wall: [0.34, 2.4, [['hiss', 0.3, 0.6, 0, 0.07, 0.016, 0.9], ['sine', 130, 40, 0, 0.45, 0.13, 1.1], ['noise', 0.7, 0.05, 0, 0.55, 0.13, 1], ['triangle', 330, 150, 0.09, 0.09, 0.02, 0.6], ['triangle', 270, 120, 0.17, 0.09, 0.02, 0.5]]],
  ritual: [0.34, 2, [['sine', 110, 52, 0, 0.5, 0.16, 1.2], ['noise', 0.35, 0.05, 0, 0.09, 0.025, 0.8], ['sine', 110, 48, 0.26, 0.7, 0.2, 1.3], ['noise', 0.35, 0.05, 0.26, 0.09, 0.025, 0.8]]],
  tick: [0.15, 1.6, [['triangle', 880, 860, 0, 0.07, 0.018, 1], ['hiss', 0.5, 0.8, 0, 0.02, 0.005, 0.6]]],
  alarm: [0.3, 1.8, [['triangle', 1174.66, 1140, 0, 0.09, 0.03, 1], ['triangle', 1174.66, 1140, 0.14, 0.11, 0.035, 1], ['sine', 110, 55, 0, 0.22, 0.07, 1.2]]],
  crack: [0.34, 2.6, [['hiss', 0.35, 0.85, 0, 0.12, 0.022, 1.1], ['sine', 160, 45, 0, 0.35, 0.1, 1], ['triangle', 2093, 1980, 0, 0.4, 0.09, 0.4], ['triangle', 3322, 3150, 0.02, 0.3, 0.06, 0.3], ['hiss', 0.6, 0.9, 0.09, 0.06, 0.012, 0.7], ['hiss', 0.6, 0.9, 0.16, 0.05, 0.01, 0.5]]],
  won: [0.4, 2.4, [['hiss', 0.3, 0.9, 0, 0.35, 0.07, 1], ['sine', 170, 32, 0, 0.9, 0.26, 1.4], ['noise', 0.8, 0.05, 0, 0.8, 0.2, 0.8], ['triangle', 3136, 2700, 0.05, 0.4, 0.08, 0.3], ['triangle', 2489, 2200, 0.13, 0.4, 0.08, 0.3], ['triangle', 3729, 3300, 0.2, 0.35, 0.07, 0.25],
    ['sine', 293.66, 293.66, 0.34, 1.4, 0.5, 0.7], ['sine', 369.99, 369.99, 0.46, 1.3, 0.5, 0.6], ['sine', 440, 440, 0.58, 1.3, 0.5, 0.6], ['sine', 587.33, 587.33, 0.7, 1.4, 0.55, 0.8]]],
  late: [0.34, 1.8, [['sine', 98, 92, 0, 1.6, 0.6, 1.2], ['sine', 138.6, 130, 0, 1.4, 0.5, 0.7], ['sine', 233.08, 220, 0.02, 1, 0.3, 0.4], ['noise', 0.2, 0.03, 0, 0.5, 0.15, 0.8]]],
  lost: [0.26, 1, [['sine', 293.66, 277.18, 0, 0.6, 0.3, 1], ['sine', 233.08, 220, 0.25, 0.9, 0.4, 1]]],
  press: [0.12, 1, [['sine', 440, 660, 0, 0.08, 0.03, 1]]],
  buy: [0.2, 1, [['sine', 587.33, 587.33, 0, 0.2, 0.07, 1], ['sine', 880, 880, 0.07, 0.3, 0.1, 0.9]]]
}
/// What is heard often exists in three pitches that take turns, so a fight does not sound like one drill.
const OFTEN = ['hit', 'clank', 'kill', 'soul'], PITCHES = [1, 1.09, 0.93]
/// The recordings from Tools/trim-audio.py: file, speed, loudest point. The computed sound takes their place until they are ready.
const FILES = {
  shift: ['sfx_gate_transition', 1, 0.28], burst: ['sfx_fire_burst', 1, 0.36], fire: ['sfx_fire_burst', 0.9, 0.3], zap: ['sfx_lightning_snap', 1, 0.3], lightning: ['sfx_lightning_snap', 0.9, 0.38],
  gust: ['sfx_wind_slash', 1, 0.24], air: ['sfx_wind_slash', 0.9, 0.32], pulse: ['sfx_stone_ward', 1, 0.42], earth: ['sfx_stone_ward', 0.9, 0.46],
  crack: ['sfx_seal_crack', 1, 0.5], won: ['sfx_seal_shatter', 1, 0.5], tick: ['sfx_countdown_tick', 1, 0.22], alarm: ['sfx_countdown_tick', 1.2, 0.42]
}
/// The great attacks repeat often: small changes of pitch and loudness, and a longer pause so that recordings do not pile up.
const ATTACKS = ['burst', 'zap', 'gust', 'pulse'], SHADES = [1, 1.06, 0.95], GAINS = [1, 0.88, 0.94]

class Sounds {
  constructor() { this.isOn = true; this.buffers = {}; this.files = {}; this.last = {}; this.turns = {}; this.voices = 0 }
  /// Browsers allow sound only after a touch.
  wake() {
    if (this.context) { if (this.context.state === 'suspended') this.context.resume(); return }
    const Context = window.AudioContext || window.webkitAudioContext
    if (!Context) return
    this.context = new Context()
    for (const name in SOUNDS) this.buffers[name] = (OFTEN.includes(name) ? PITCHES : [1]).map(pitch => this.render(...SOUNDS[name], pitch))
    for (const name in AUDIO) this.context.decodeAudioData(Uint8Array.from(atob(AUDIO[name]), one => one.charCodeAt(0)).buffer, buffer => {
      let loudest = 0
      for (const sample of buffer.getChannelData(0)) loudest = Math.max(loudest, Math.abs(sample))
      if (loudest > 0) this.files[name] = { buffer, loudest }
    }, () => {})
  }
  render(peak, drive, layers, pitch) {
    const rate = this.context.sampleRate, total = Math.max(...layers.map(l => l[3] + l[4])), mix = new Float32Array(Math.floor(total * rate))
    for (const [wave, start, end, delay, seconds, decay, level] of layers) {
      const first = Math.floor(delay * rate)
      let turn = 0, smooth = 0
      for (let i = 0; i < Math.floor(seconds * rate) && first + i < mix.length; i++) {
        const time = i / rate, glide = start + (end - start) * time / seconds
        let value
        if (wave === 'noise' || wave === 'hiss') {
          const now = Math.random() * 2 - 1
          smooth += (now - smooth) * glide
          value = wave === 'noise' ? smooth : now - smooth
        } else {
          turn = (turn + glide * pitch / rate) % 1
          value = wave === 'sine' ? Math.sin(2 * Math.PI * turn) : 4 * Math.abs(turn - 0.5) - 1
        }
        mix[first + i] += value * level * Math.exp(-time / decay) * Math.min(time / 0.002, 1) * Math.min((seconds - time) / 0.006, 1)
      }
    }
    // Driving it into the limit makes the first blow dense and short.
    let loudest = 0
    for (const sample of mix) loudest = Math.max(loudest, Math.abs(sample))
    const buffer = this.context.createBuffer(1, mix.length, rate), channel = buffer.getChannelData(0)
    for (let i = 0; i < mix.length; i++) channel[i] = Math.tanh(mix[i] / loudest * drive) / Math.tanh(drive) * peak
    return buffer
  }
  /// At most three new sounds in a frame, the most important ones first.
  playSome(names) {
    let left = 3
    for (const name of names) if (left > 0 && this.play(name)) left--
  }
  /// Tells whether it was played. The same sound needs a short pause, and twelve voices are the most.
  play(name) {
    if (!this.isOn || !this.context || this.context.state !== 'running' || !this.buffers[name]) return false
    const now = this.context.currentTime
    if (now - (this.last[name] ?? -1) < (ATTACKS.includes(name) ? 0.16 : name === 'hit' || name === 'clank' ? 0.09 : 0.055) || this.voices >= 12) return false
    this.last[name] = now
    const source = this.context.createBufferSource(), [title, speed, peak] = FILES[name] ?? [], file = this.files[title]
    const shades = file && ATTACKS.includes(name) ? SHADES : [1]
    const turn = this.turns[name] = ((this.turns[name] ?? -1) + 1) % (file ? shades.length : this.buffers[name].length)
    if (file) {
      const volume = this.context.createGain()
      volume.gain.value = peak * GAINS[turn] / file.loudest
      source.buffer = file.buffer
      source.playbackRate.value = speed * shades[turn]
      source.connect(volume).connect(this.context.destination)
    } else {
      source.buffer = this.buffers[name][turn]
      source.connect(this.context.destination)
    }
    this.voices++
    source.onended = () => this.voices--
    source.start()
    return true
  }
}
