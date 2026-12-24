#!/usr/bin/env python3
"""Builds assets/audio/sfx/*.ogg and the ambience loops from free recordings.

Sources (not stored in this repository; see documentation/AUDIO_CREDITS.md):
  O  Oculus Audio Pack 1, (c) 2015 Oculus VR, LLC, CC BY 4.0
     git clone https://github.com/facebookincubator/meta-open-sound
     -> corpora/oculus-audio-pack/ogg
  X  npm package sfxbrew 0.5.0, folder samples/ (Freesound recordings, CC0)
  K  npm package game-sound-effects 0.2.5, folder public/sounds
     (Kenney and OpenGameArt recordings, CC0)

usage: build_sfx.py O_DIR X_DIR K_DIR OUT_DIR
"""
import subprocess, sys
import numpy as np

SR = 44100
O, X, K, OUT = sys.argv[1:5]
ROOT = {"O": O, "X": X, "K": K}
_cache = {}


def load(ref):
    if ref not in _cache:
        k, p = ref.split(":")
        r = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{ROOT[k]}/{p}", "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                           capture_output=True, check=True).stdout
        _cache[ref] = np.frombuffer(r, np.float32).copy()
    return _cache[ref]


def layer(ref, gain=0.0, start=0.0, dur=9.0, pitch=1.0, at=0.0, lead=False):
    """One recording: cut out, start trimmed to the attack, peak set to `gain` dB."""
    x = load(ref)[int(start * SR):int((start + dur) * SR)].copy()
    if not lead:                               # drop the silence before the attack
        on = np.argmax(np.abs(x) > 0.08 * np.abs(x).max())
        x = x[max(0, on - 60):]
    if pitch != 1.0:
        n = int(len(x) / pitch)
        x = np.interp(np.arange(n) * pitch, np.arange(len(x)), x)
    x = x / np.abs(x).max() * 10 ** (gain / 20)
    f = min(len(x) // 3, int(0.03 * SR))
    x[-f:] *= np.linspace(1, 0, f)
    x[:40] *= np.linspace(0, 1, 40)
    return np.concatenate([np.zeros(int(at * SR)), x])


def mix(parts, peak, length):
    y = np.zeros(int(length * SR))
    for p in parts:
        n = min(len(p), len(y))
        y[:n] += p[:n]
    y = np.tanh(y * 1.1)                       # rounds the sum off instead of clipping it
    f = int(min(0.08, length * 0.3) * SR)
    y[-f:] *= np.linspace(1, 0, f) ** 2
    return y / np.abs(y).max() * 10 ** (peak / 20)


def save(name, y, q=5):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis",
                    "-q:a", str(q), f"{OUT}/{name}.ogg"], input=y.astype(np.float32).tobytes(), check=True)


L = layer
Ow = lambda n, i: f"O:{n}_OS_{i:02d}.ogg"
CLASH = [(0.05, .7), (0.93, .5), (1.83, .7), (2.60, .6), (3.62, .55), (4.53, .75), (5.43, .75), (6.33, .7)]
SHIELD = [0.04, 0.65, 1.25, 1.86, 2.42, 3.02]
sw = lambda i, g=0.0, p=1.0: L("X:sword-clash.mp3", g, CLASH[i][0], CLASH[i][1], p)
sh = lambda i, g=0.0, p=1.0: L("X:shield-block.mp3", g, SHIELD[i], 0.55, p)

R = {}   # name: (peak dB, length s, [variants, each a list of layers])
# blade on blade: the ring of the steel, with a short body under it
R["parry"] = (-3, 1.0, [[sw(i), L(Ow("WEAPSwrd_SwordClash", 1), -7, pitch=p), L(Ow("METLImpt_MetalHitSurface", 5), -13)]
                        for i, p in [(0, 1.0), (2, 1.08), (5, .94), (6, 1.04), (7, .98)]])
# blade on a raised shield: duller, a knock of hide and wood
R["block"] = (-5, .55, [[sh(i, -2, .9), L(Ow("METLImpt_MetalHitSurface", 5), -5, pitch=p), L(f"K:opengameart/wood_chop-{w}.mp3", -4, pitch=.9),
                         L(Ow("FGHTImpt_Kick", 4), -8)] for i, p, w in [(0, .9, 4), (2, 1.0, 2), (3, .82, 4), (5, .95, 2)]])
# a cut that lands: the blade's edge, cloth, and the body under it
R["hit"] = (-5, .4, [[L(Ow("FGHTImpt_PunchHarder", p), -1), L(Ow("WEAPSwrd_Sword", 1), -8, dur=.2, pitch=q), L(Ow("CLOTHMvmt_ClothingMovement", c), -9, dur=.3)]
                     for p, q, c in [(1, 1.0, 1), (4, 1.1, 2), (3, .92, 4), (1, 1.18, 2)]])
R["heavy"] = (-6, .6, [[L(Ow("FGHTImpt_PunchHardest", 1), 0, pitch=p), L(Ow("FGHTImpt_Kick", k), -5), L(f"K:opengameart/ground_slam-{g}.mp3", -9)]
                       for p, k, g in [(1.2, 3, 2), (1.3, 4, 5), (1.12, 2, 2)]])
R["swing"] = (-8, .3, [[L(Ow("WHSH_WhooshSmall", i), 0, lead=True), L(Ow("SWSH_Swoosh", s), -5, pitch=1.6)] for i, s in [(1, 1), (2, 3), (3, 5)]])
R["swing_heavy"] = (-6, .45, [[L(Ow("WHSH_WhooshMedium", i), 0, pitch=.85, lead=True), L(Ow("SWSH_Swoosh", s), -3)] for i, s in [(1, 6), (2, 4), (3, 2)]])
R["warn"] = (-9, .6, [[L(Ow("WEAPSwrd_SwordScrape", i), 0, pitch=p)] for i, p in [(1, .85), (2, .8)]])
R["guard_break"] = (-3, 1.4, [[L(Ow("WEAPSwrd_SwordClash", 1), -2, pitch=.8), L(Ow("METLImpt_MetalObjDrop", 3), -6, at=.10), L(Ow("DOORMetl_HatchClose", 1), -4, pitch=1.3), sw(0, -4, .85)]])
R["hurt"] = (-7, .6, [[L(Ow("FGHTImpt_PunchHarder", p), 0), L(Ow(v, i), -7, at=.03)]
                      for p, v, i in [(4, "VOXMale_Male01Hurt", 1), (1, "VOXMale_Male01Hurt", 3), (3, "VOXMale_Male02Hurt", 1)]])
R["fall"] = (-9, 1.0, [[L(Ow("CLOTHMvmt_MovementWithGear", c), -5), L(Ow("FEETHmn_ShoeDirtLand", i), 0, at=.32, pitch=.8), L("X:land.mp3", -4, 1.5, .55, at=.33)] for c, i in [(1, 1), (3, 2)]])
R["step"] = (-12, .3, [[L(Ow("FEETHmn_ShoeDirtRun", i), 0)] for i in range(1, 6)])
R["jump"] = (-12, .4, [[L(Ow("CLOTHMvmt_ClothingMovement", 2), 0), L(Ow("FEETHmn_ShoeDirtRun", 3), -4)]])
R["land"] = (-9, .6, [[L(Ow("FEETHmn_ShoeDirtLand", i), 0), L(Ow("CLOTHMvmt_MovementWithGear", 2), -10)] for i in (1, 2)])
R["dodge"] = (-9, .5, [[L(Ow("CLOTHMvmt_ClothingMovement", c), 0), L(Ow("FEETHmn_ShoeDirtRun", s), -4, at=.05), L(Ow("SWSH_Swoosh", 2), -8)] for c, s in [(1, 1), (4, 2)]])
hoof = lambda i, g, at=0.0: [L(Ow("FEETHmn_ShoeDirtRun", i), g, pitch=.62, at=at), L(Ow("FGHTImpt_Kick", 3 + i % 2), g - 5, pitch=1.3, at=at)]
R["hoof"] = (-9, .42, [hoof(a, 0) + hoof(b, -3, .11) for a, b in [(1, 4), (2, 5), (4, 3), (5, 1)]])
R["hoof_land"] = (-5, .8, [hoof(4, 0) + hoof(5, -1, .07) + hoof(1, -4, .2) + [L(Ow("FEETHmn_ShoeDirtLand", 1), -4, pitch=.7)]])
R["horse_jump"] = (-9, .8, [[L(Ow("CLOTHMvmt_MovementWithGear", 3), 0), L(Ow("SWSH_Swoosh", 2), -2, pitch=.8)] + hoof(2, -3)])
R["horse_hurt"] = (-6, 1.2, [[L(Ow("ANMLHors_HorseNeighAmbient", 1), 0, pitch=1.06), L(Ow("FGHTImpt_PunchHarder", 4), -3)]])
R["neigh"] = (-6, 1.6, [[L(Ow("ANMLHors_HorseNeigh", 1), 0)], [L(Ow("ANMLHors_HorseNeigh", 1), 0, pitch=.93)]])
R["snort"] = (-12, 1.2, [[L(Ow("ANMLHors_HorseNeighAmbient", 1), 0, pitch=.92)]])
R["mount"] = (-9, .9, [[L("O:OBJBag_KnapsackLeatherOpen_OS_01.ogg", -2, dur=.6), L(Ow("CLOTHMvmt_MovementWithGear", 1), 0)]])
AR = [0.04, 0.84, 1.67, 2.46, 3.26]
R["bow"] = (-7, .7, [[L("X:arrow.mp3", 0, AR[0], .7, p), L("X:arrow.mp3", -8, AR[1], .7)] for p in (1.0, 1.1)])
R["spike"] = (-6, .5, [[L("X:arrow.mp3", -2, AR[i], .6), L("K:opengameart/wood_chop-2.mp3", -5, pitch=p)] for i, p in [(2, 1.0), (3, 1.15), (4, .9)]])      # an arrow strikes
R["arrow_volley"] = (-7, 1.4, [[L("X:arrow.mp3", -k * 1.2, AR[k % 2], .7, 1.0 + .06 * k, at=.09 * k + .03 * (k % 3)) for k in range(7)]])
R["branch"] = (-5, .5, [[L(f"K:opengameart/wood_chop-{w}.mp3", 0), L(f"K:opengameart/twig_snap-{t}.mp3", -6, dur=.3)] for w, t in [(4, 1), (2, 2), (4, 2)]])
R["crumble"] = (-5, 1.3, [[L("O:WOODImpt_LargeWoodDrop_OS_01.ogg", 0, pitch=1.5), L("K:opengameart/wood_chop-1.mp3", -3), L("K:opengameart/wood_chop-4.mp3", -4, at=.16),
                           L("K:opengameart/twig_snap-1.mp3", -8, at=.07)]])
R["victory"] = (-5, 3.2, [[L("X:drum-center-loud.mp3", -9), L("X:drum-edge-loud.mp3", -11, at=.42), L("X:drum-edge-loud.mp3", -10, at=.63), L("X:drum-center-loud.mp3", -7, at=.84)]
                               + [L("X:drum-rim.mp3", -3, at=t, pitch=1.7) for t in (0, .21, .42, .63, .84)]
                               # wood strikes on top: a phone speaker cannot carry the drum alone
                               + [L("O:UIClick_WoodConfirm_OS_01.ogg", 0, at=t) for t in (0, .42, .63, .84)]])
R["checkpoint"] = (-12, 1.6, [[L("X:drum-rim.mp3", 0, pitch=1.6), L("X:drum-center-soft.mp3", -10), L("O:UIClick_WoodConfirm_OS_01.ogg", 0)]])
R["ui"] = (-14, .25, [[L("O:UIClick_WoodConfirm_OS_01.ogg", 0)]])

if __name__ == "__main__":
    for name, (peak, length, variants) in R.items():
        for i, v in enumerate(variants):
            save(f"{name}_{i + 1}", mix(v, peak, length))
    # ambience: the packs' own seamless loops, at a lower rate
    for src, name, a, d in [("O:WATRFlow_River_LOOP_01.ogg", "river", 0, 20), ("O:WINDVege_LightWindTreesBirds_LOOP_01.ogg", "pass_air", 0, 40)]:
        x = load(src)
        n, f = int(d * SR), int(1.5 * SR)
        y = x[:n + f].copy()                   # crossfade the end into the start
        w = np.sqrt(np.linspace(0, 1, f))
        y[:f] = y[:f] * w + y[n:n + f] * w[::-1]
        y = y[:n]
        save("../music/" + name, y / np.abs(y).max() * .7, 2)
