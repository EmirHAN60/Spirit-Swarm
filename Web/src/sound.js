// Every sound is computed. Sources/Audio/SoundRecipe.swift holds the same recipes.
// A layer: wave, pitch from, pitch to (or brightness of noise), delay, seconds, decay, level.
const SOUNDS = {
  hit: [0.07, [['triangle', 520, 300, 0, 0.06, 0.02, 1], ['noise', 0.7, 0.3, 0, 0.04, 0.012, 0.5]]],
  kill: [0.13, [['triangle', 340, 90, 0, 0.16, 0.05, 1], ['noise', 0.5, 0.1, 0, 0.12, 0.04, 0.8]]],
  soul: [0.09, [['sine', 1046.5, 1318.51, 0, 0.13, 0.05, 1]]],
  born: [0.11, [['sine', 783.99, 1174.66, 0, 0.16, 0.06, 1], ['sine', 1567.98, 1567.98, 0.05, 0.14, 0.04, 0.4]]],
  fade: [0.08, [['sine', 420, 180, 0, 0.18, 0.07, 1]]],
  shift: [0.26, [['sine', 392, 784, 0, 0.35, 0.16, 1], ['sine', 587.33, 1174.66, 0.08, 0.4, 0.15, 0.7], ['noise', 0.15, 0.6, 0, 0.3, 0.12, 0.4]]],
  link: [0.16, [['triangle', 196, 392, 0, 0.3, 0.14, 1], ['sine', 1174.66, 1567.98, 0.05, 0.25, 0.08, 0.5]]],
  cut: [0.2, [['noise', 0.9, 0.2, 0, 0.14, 0.04, 1], ['triangle', 880, 220, 0, 0.16, 0.05, 0.7]]],
  tear: [0.2, [['noise', 0.4, 0.05, 0, 0.25, 0.08, 1], ['triangle', 160, 70, 0, 0.25, 0.09, 0.8]]],
  warn: [0.09, [['sine', 233.08, 311.13, 0, 0.3, 0.15, 1], ['sine', 246.94, 329.63, 0, 0.3, 0.15, 0.6]]],
  blast: [0.3, [['sine', 130, 42, 0, 0.45, 0.14, 1], ['noise', 0.45, 0.04, 0, 0.4, 0.1, 0.9]]],
  wall: [0.32, [['noise', 0.6, 0.05, 0, 0.6, 0.15, 1], ['triangle', 120, 50, 0, 0.5, 0.15, 0.9], ['noise', 0.8, 0.3, 0.12, 0.2, 0.05, 0.5]]],
  obelisk: [0.3, [['sine', 293.66, 293.66, 0, 0.9, 0.35, 1], ['sine', 440, 440, 0.08, 0.9, 0.3, 0.8], ['sine', 880, 880, 0.16, 0.7, 0.2, 0.5]]],
  open: [0.34, [['noise', 0.9, 0.1, 0, 0.7, 0.2, 0.8], ['sine', 293.66, 587.33, 0, 0.9, 0.4, 1], ['sine', 1174.66, 880, 0.1, 0.6, 0.2, 0.5]]],
  won: [0.32, [['sine', 293.66, 293.66, 0, 1, 0.4, 1], ['sine', 369.99, 369.99, 0.14, 1, 0.4, 0.9], ['sine', 440, 440, 0.28, 1, 0.4, 0.9], ['sine', 587.33, 587.33, 0.42, 1.3, 0.5, 1]]],
  lost: [0.26, [['sine', 293.66, 277.18, 0, 0.6, 0.3, 1], ['sine', 233.08, 220, 0.25, 0.9, 0.4, 1]]],
  press: [0.12, [['sine', 440, 660, 0, 0.08, 0.03, 1]]],
  buy: [0.2, [['sine', 587.33, 587.33, 0, 0.2, 0.07, 1], ['sine', 880, 880, 0.07, 0.3, 0.1, 0.9]]]
}

class Sounds {
  constructor() { this.isOn = true; this.buffers = {}; this.last = {}; this.voices = 0 }
  /// Browsers allow sound only after a touch.
  wake() {
    if (this.context) { if (this.context.state === 'suspended') this.context.resume(); return }
    const Context = window.AudioContext || window.webkitAudioContext
    if (!Context) return
    this.context = new Context()
    for (const name in SOUNDS) this.buffers[name] = this.render(...SOUNDS[name])
  }
  render(peak, layers) {
    const rate = this.context.sampleRate, total = Math.max(...layers.map(l => l[3] + l[4])), mix = new Float32Array(Math.floor(total * rate))
    for (const [wave, start, end, delay, seconds, decay, level] of layers) {
      const first = Math.floor(delay * rate)
      let turn = 0, smooth = 0
      for (let i = 0; i < Math.floor(seconds * rate) && first + i < mix.length; i++) {
        const time = i / rate, glide = start + (end - start) * time / seconds
        let value
        if (wave === 'noise') { smooth += (Math.random() * 2 - 1 - smooth) * glide; value = smooth } else {
          turn = (turn + glide / rate) % 1
          value = wave === 'sine' ? Math.sin(2 * Math.PI * turn) : 4 * Math.abs(turn - 0.5) - 1
        }
        mix[first + i] += value * level * Math.exp(-time / decay) * Math.min(time / 0.002, 1) * Math.min((seconds - time) / 0.006, 1)
      }
    }
    let loudest = 0
    for (const sample of mix) loudest = Math.max(loudest, Math.abs(sample))
    const buffer = this.context.createBuffer(1, mix.length, rate), channel = buffer.getChannelData(0)
    for (let i = 0; i < mix.length; i++) channel[i] = mix[i] / loudest * peak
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
    if (now - (this.last[name] ?? -1) < (name === 'hit' ? 0.09 : 0.055) || this.voices >= 12) return false
    this.last[name] = now
    const source = this.context.createBufferSource()
    source.buffer = this.buffers[name]
    source.connect(this.context.destination)
    this.voices++
    source.onended = () => this.voices--
    source.start()
    return true
  }
}
