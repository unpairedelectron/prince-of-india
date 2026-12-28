# Audio credits

Built by `tools/audio_pipeline/build_sfx.py` (which lists exactly what goes into each sound).

| Source | Author | Licence | Used for |
|---|---|---|---|
| Oculus Audio Pack 1 (via github.com/facebookincubator/meta-open-sound) | (c) 2015 Oculus VR, LLC | **CC BY 4.0: credit is required** (https://creativecommons.org/licenses/by/4.0/) | Blades, blows, whooshes, hooves, footsteps, horse, cloth, wood, river and wind. Cut, pitched and layered. |
| "sword against sword", Freesound 568790 | Fenodyrie | CC0 | Blade on blade |
| "Shield / sword hits", Freesound 182112 | PixelsphereStudios | CC0 | Blade on shield |
| Arrows, Freesound 394180, 384917, 521242 | saturdaysoundguy, Ali_6868, cyoung510 | CC0 | Bows and arrows |
| "Human Impact on Ground", Freesound 364690 | alegemaate | CC0 | Men falling |
| Bass drum strokes, Freesound 856549-856559 | sazanami12 | CC0 | Victory and checkpoint |
| Kenney / OpenGameArt sounds (npm game-sound-effects 0.2.5) | Kenney and OpenGameArt authors | CC0 | Wood, twigs, ground impact |
| Elephant, peacock, kettledrums, war cry (0.10.0, 0.11.0) | Our own `elephant_sfx.py`, computed, no recording | Original | Man Singh's elephant, the hills, the last stand, Pratap's war cry |

The credit for the Oculus pack is shown in the game under Credits. Keep it there.
Chosen and checked by measurement (attack, length, loudness, brightness), **not by ear**.

## Music (0.5.1)
The 16-second synthesised loops are gone: the owner said they gave them a headache. Five new pieces are composed and
recorded by `tools/audio_pipeline/build_music.py`. The tunes are original. Each keeps to one raga over a tanpura drone.

| Piece | Raga, speed | Where | Battle layer |
|---|---|---|---|
| `mewar` | Bhoopali, 60 | Menu, map, end of Dewair | - |
| `ghati` | Madhmad Sarang, 84 | Haldighati: the ride and the ghati | `ghati_fight` |
| `dawn` | Durga, 80 | Dewair | `dawn_fight` |
| `varsha` (0.6.0) | Desh, 66 | The Aravalli hills | `varsha_fight` |
| `raat` (0.7.0) | Bageshri, 60 | Kumbhalgarh by night | `raat_fight` |
| `sanjh` (0.8.0) | Yaman, 63 | Udaipur, the lake and the city | `sanjh_fight` |
| `duel` | Malkauns, 72 | All the commanders' duels | `duel_fight`, grows as he weakens |
| `farewell` | Shivaranjani, 54 | After Bahlol Khan: Chetak's last ride; the evening at Chavand | - |

A battle layer (tabla, big drum, low strings) is exactly as long as its piece and plays silently beside it.
`Audio.tension(k)` brings it in over 1.4 s and lets it die away over 5 s; `side_level.gd` `_score` sets k from who is fighting.

Instruments: flute, sitar, harp, guitar, strings, taiko and concert drum from **MuseScore General (HQ)**, MIT licence, some
parts CC0 or public domain (`tools/audio_pipeline/MUSESCORE_GENERAL_LICENCE.txt`; credit shown in the game, keep it there).
The tanpura and tabla are computed by our own script. A recording session with real players would still be better.

Stored at 22.05 kHz: nothing in the music lies above about 9 kHz, and the files are 40% smaller. It saves no memory in a
browser: the engine decodes each piece at its own rate, about 32 MB a layer. On Android it is decoded as it plays. Effects play 3 dB
lower since 0.5.1 and a limiter sits on the output, because a dozen blades at once used to reach full scale.

Measured, **not heard by the developer** (no speakers here): 80-112 s a piece, -21 to -23 LUFS (the old ones about
-18 to -19), no clipping, loops without a step, 2-5 kHz turned down on the sitar and flute. **Whether it is pleasant is
for a person to say.**

## Voices (1.8.0)
124 files, 62 lines in Hindi and in English. **Made by computer, no person was recorded and no real voice was copied.** The speaker is Kokoro-82M v1.0 (hexgrad), Apache License 2.0,
taken from the releases of `k2-fsa/sherpa-onnx`; its licence file came with it. Each man is a mixture of several of its voices, then pitch, size, a little room and level with ffmpeg
(`tools/audio_pipeline/make_voices.py`). The model itself is not in the game. The Hindi Piper voice "pratham" was left out: its recordings seem not to be free for commercial use.
