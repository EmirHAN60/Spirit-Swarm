"""Makes the sound files of the game from EmirHAN's recordings in Tools/audio.

Needs numpy and ffmpeg. Each file is cut to the part that is heard, made mono at 44.1 kHz (the rate of the sound engine),
and leveled so that its loudest point is at -1 dB. How loud it plays in the game is set in Sources/Audio/SoundRecipe.swift.
The app gets WAV files in Resources/Audio, the browser version gets small MP3 copies in Web/src/audio.
"""
import subprocess
import wave
from pathlib import Path

import numpy as np

root = Path(__file__).resolve().parent.parent
RATE = 44_100
PEAK = 10 ** (-1 / 20)
# Where the sound begins in the recording, how long it is in seconds, and how hard it is driven into its limit.
# More than 0 makes thin, sharp sounds denser, so they are heard over a fight. A sound has to start with what happens on the screen,
# so a slow rise before the first blow goes too. The seal cracks only after two seconds of faint creaking.
CUTS = {
    "sfx_countdown_tick": (0, 0.6, 1.2),
    "sfx_fire_burst": (0.26, 1.25, 2),
    "sfx_gate_transition": (0.46, 1.8, 1.2),
    "sfx_lightning_snap": (0.025, 0.46, 3),
    "sfx_seal_crack": (2.135, 0.8, 3),
    "sfx_seal_shatter": (0.015, 2.2, 1.5),
    "sfx_stone_ward": (0.105, 1.8, 0),
    "sfx_wind_slash": (0.15, 0.6, 0),
}

for name, (start, seconds, drive) in CUTS.items():
    source = root / "Tools" / "audio" / f"{name}.wav"
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", source, "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    both = np.frombuffer(raw, np.float32).reshape(-1, 2).astype(np.float64)
    first = round(start * RATE)
    sound = both[first : first + round(seconds * RATE)].mean(1)
    sound -= sound.mean()
    # Short ramps, so neither end clicks. The end fades like an echo.
    time = np.arange(len(sound)) / RATE
    fade = min(0.35, seconds * 0.4)
    sound *= np.minimum(time / 0.0015, 1) * np.minimum((seconds - time) / fade, 1) ** 1.5
    sound /= np.abs(sound).max()
    if drive:
        sound = np.tanh(sound * drive) / np.tanh(drive)
    sound *= PEAK / np.abs(sound).max()
    target = root / "Resources" / "Audio" / f"{name}.wav"
    target.parent.mkdir(exist_ok=True)
    with wave.open(str(target), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(np.round(sound * 32767).astype("<i2").tobytes())
    small = root / "Web" / "src" / "audio" / f"{name}.mp3"
    small.parent.mkdir(exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", target, "-map_metadata", "-1", "-b:a", "96k", small], check=True)
    blocks = [np.sqrt((sound[at : at + 2205] ** 2).mean()) for at in range(0, len(sound) - 2205, 1102)]
    early = np.argmax(np.abs(sound) > 0.35) / RATE
    print(f"{name}: {seconds:.2f} s, peak {20 * np.log10(np.abs(sound).max()):.1f} dB, loudest 50 ms {20 * np.log10(max(blocks)):.1f} dB, first blow after {early * 1000:.0f} ms")
