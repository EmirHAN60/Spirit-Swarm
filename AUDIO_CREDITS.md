# Audio credits

Eight sounds of Spirit Swarm were generated with [ElevenLabs](https://elevenlabs.io) Sound Effects on 2026-12-27, in EmirHAN's account and
under an active paid Starter plan. All eight were regenerated that day and replace the earlier versions made on the free plan, none of which are used in the game.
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

| File | Prompt | Variant |
| --- | --- | --- |
| `sfx_fire_burst.wav` | short crisp fire whoosh burst, ember crackle, tight tail, game sfx | 1 |
| `sfx_lightning_snap.wav` | sharp electric lightning snap, purple arc crackle, ultra short, game sfx | 3 |
| `sfx_wind_slash.wav` | fast airy wind blade slash, clean whoosh, no reverb, game sfx | 4 |
| `sfx_stone_ward.wav` | heavy stone shield thud, subtle golden chime, low resonant knock, short | 2 |
| `sfx_seal_crack.wav` | ancient stone seal crack, brittle fracture, crisp dry sfx | 2 |
| `sfx_seal_shatter.wav` | glass and stone barrier shatter, deep sub boom, talisman burst, game sfx | 4 |
| `sfx_countdown_tick.wav` | tense wooden taiko drum tick, low pulse, dry, short | 2 |
| `sfx_gate_transition.wav` | ethereal spirit chime, soft harmonic swell, short tail | 2 |

**Changes:** the downloads (WAV, 48 kHz stereo) are in `Tools/audio`. `Tools/trim-audio.py` cuts silence and slow lead-ins, makes them mono at
44.1 kHz, makes some of them denser and sets the loudest point to -1 dB. The browser version uses MP3 copies of the same files.

**License:** ElevenLabs allows commercial use of sounds generated during a paid subscription
([help page](https://elevenlabs.io/docs/help-center/legal/can-i-publish-the-content-i-generate-on-the-platform)). It does not allow passing sounds on as
isolated audio files ([sound effects terms](https://elevenlabs.io/sound-effects-terms)), so a public repository should not hold them. Both pages were read on 2026-12-27.
