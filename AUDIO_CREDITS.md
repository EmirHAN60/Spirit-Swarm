# Audio credits

Eight sounds of Spirit Swarm were generated with [ElevenLabs](https://elevenlabs.io) Sound Effects by EmirHAN and added on 2026-12-27.
All other sounds are computed by the game itself (`Sources/Audio/SoundRecipe.swift`) and contain no recordings.

| File in `Resources/Audio` | Heard when |
| --- | --- |
| `sfx_fire_burst.wav` | An ember bursts; lower, when the swarm takes the fire gate |
| `sfx_lightning_snap.wav` | A chain bolt strikes; lower, at the lightning gate |
| `sfx_wind_slash.wav` | A blade of wind flies; lower, at the wind gate |
| `sfx_stone_ward.wav` | The stone ward goes up; lower, at the gold gate |
| `sfx_seal_crack.wav` | The shrine seal loses a third of its strength |
| `sfx_seal_shatter.wav` | The seal breaks |
| `sfx_countdown_tick.wav` | Each of the last seconds at the seal; higher and louder in the last three |
| `sfx_gate_transition.wav` | The swarm goes through any gate |

**Converted file:** one of the eight was generated as `.ogg` and converted to `.wav` before it was added. By its encoder tag, which differs from
that of the other seven, this is most likely `sfx_fire_burst.wav`.

**Changes:** the originals are in `Tools/audio`. `Tools/trim-audio.py` cuts silence and slow lead-ins, makes them mono at 44.1 kHz, sets the loudest
point to -1 dB and makes the seal crack and the lightning snap a little denser. The browser version uses MP3 copies of the same files.

**License, to check before release:** ElevenLabs allows commercial use only for sounds generated during a paid subscription
([help page](https://elevenlabs.io/docs/help-center/legal/can-i-publish-the-content-i-generate-on-the-platform)), and does not allow passing sounds on as
isolated audio files ([sound effects terms](https://elevenlabs.io/sound-effects-terms)). Both pages were read on 2026-12-27.
