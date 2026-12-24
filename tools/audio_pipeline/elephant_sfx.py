"""The elephant's voice and tread, and the peacock's call, made from nothing: python3 elephant_sfx.py outdir
A trumpet is lips buzzing into a long tube: a rough pulse train through the tube's
resonances, with breath in it. Kept dark above 4 kHz, so that it does not hurt."""
import sys, os, subprocess, tempfile, wave
import numpy as np
OUT = sys.argv[1]; SR = 44100
def ramp(keys, n):
    t = np.arange(n) / SR; return np.interp(t, [k[0] for k in keys], [k[1] for k in keys])
def reson(x, f, q, g):
    w = 2 * np.pi * f / SR; a = np.sin(w) / (2 * q); b0, a0, a1, a2 = a, 1 + a, -2 * np.cos(w), 1 - a; y = np.zeros_like(x); x1 = x2 = y1 = y2 = 0.0
    for i, v in enumerate(x):
        o = (b0 * v - b0 * x2 - a1 * y1 - a2 * y2) / a0; x2, x1, y2, y1 = x1, v, y1, o; y[i] = o
    return y * g
def low(x, f):
    X = np.fft.rfft(x); k = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(X / np.sqrt(1 + (k / f) ** 6), len(x))
def high(x, f):
    X = np.fft.rfft(x); k = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(X * (k / f) ** 2 / np.sqrt(1 + (k / f) ** 4), len(x))
def air(x, rng, tail=.9, wet=.22):                       # the open valley answers
    n = int(tail * SR); h = rng.standard_normal(n) * np.exp(-np.arange(n) / SR * 5.5); h[:int(.03 * SR)] = 0; h = low(h, 1800); L = len(x) + n
    y = np.fft.irfft(np.fft.rfft(x, L) * np.fft.rfft(h / np.sqrt((h ** 2).sum()), L), L); return np.pad(x, (0, n)) + wet * y
def save(name, x, peak):
    x = x / np.abs(x).max() * peak; n = int(.01 * SR); x[-n:] *= np.linspace(1, 0, n)
    with tempfile.TemporaryDirectory() as d:
        with wave.open(d + "/a.wav", "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", d + "/a.wav", "-c:a", "libvorbis", "-q:a", "4", os.path.join(OUT, name + ".ogg")], check=True)
    print(name, round(len(x) / SR, 2), "s")
def trumpet(take, secs, f0, seed):
    rng = np.random.default_rng(seed); n = int(secs * SR); f = ramp(f0, n)
    wob = low(rng.standard_normal(n), 14); wob /= np.abs(wob).max(); f = f * (1 + .035 * wob + .012 * np.sin(2 * np.pi * 27 * np.arange(n) / SR)); ph = np.cumsum(f) / SR
    src = sum(np.sin(2 * np.pi * k * ph + k) / k ** .75 for k in range(1, 14)); src = np.tanh(1.6 * src)
    src *= 1 + .38 * np.sin(np.pi * ph) + .16 * np.sin(2 * np.pi * 61 * np.arange(n) / SR)       # the rattle under the note
    src += .35 * low(rng.standard_normal(n), 3000)
    y = reson(src, 620, 2.2, 1.0) + reson(src, 1180, 3.0, .85) + reson(src, 2050, 4.0, .42) + reson(src, 310, 1.5, .5)
    y = high(y, 170); e = ramp([(0, 0), (.05, .6), (.16, 1), (secs * .62, .92), (secs * .82, .5), (secs, 0)], n); save("trumpet_%d" % take, air(low(y * e, 3800), rng), .72)
trumpet(1, 1.55, [(0, 210), (.10, 380), (.28, 455), (.75, 470), (1.10, 405), (1.55, 250)], 1)
trumpet(2, 1.15, [(0, 240), (.08, 430), (.40, 520), (.70, 480), (1.15, 270)], 2)
def rumble(take, secs, f, seed):
    rng = np.random.default_rng(seed); n = int(secs * SR); j = low(rng.standard_normal(n), 9); j /= np.abs(j).max(); ph = np.cumsum(f * (1 + .12 * j)) / SR
    p = np.exp(-((ph % 1) * 7)); x = high(p - p.mean(), 40); x += .25 * low(rng.standard_normal(n), 500) * p; y = reson(x, 95, 2, 1) + reson(x, 210, 2.5, .8) + reson(x, 430, 3, .35)
    save("rumble_%d" % take, air(y * ramp([(0, 0), (.25, 1), (secs * .7, .8), (secs, 0)], n), rng, .5, .15), .66)
rumble(1, 1.7, 31, 5)
for k in range(3):
    rng = np.random.default_rng(20 + k); n = int(.55 * SR); t = np.arange(n) / SR; f = 34 + (46 + 5 * k) * np.exp(-t * 26)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9) + .8 * np.sin(2 * np.pi * np.cumsum(f * 2.03) / SR) * np.exp(-t * 17)
    x += .55 * low(rng.standard_normal(n), 420) * np.exp(-t * 20) + .16 * high(low(rng.standard_normal(n), 2600), 700) * (np.exp(-t * 12) - np.exp(-t * 60))
    save("elephant_step_%d" % (k + 1), x * np.minimum(1, t / .004), .85)
def peacock(take, seed, up=1.0):                             # "may-AW": far off among the trees
    rng = np.random.default_rng(seed); out = np.zeros(0)
    for k, (secs, amp) in enumerate(((.62, 1.0), (.50, .7))):
        n = int(secs * SR); f = ramp([(0, 520 * up), (.10, 690 * up), (.24, 1010 * up), (secs * .7, 930 * up), (secs, 560 * up)], n); ph = np.cumsum(f * (1 + .006 * np.sin(2 * np.pi * 31 * np.arange(n) / SR))) / SR
        x = sum(np.sin(2 * np.pi * j * ph) / j ** 1.1 for j in range(1, 6)); y = reson(x, 1000, 2.0, 1) + reson(x, 2100, 3.5, .4) + .12 * high(low(rng.standard_normal(n), 3500), 900)
        out = np.concatenate([out, amp * y * ramp([(0, 0), (.06, .5), (.22, 1), (secs * .75, .7), (secs, 0)], n), np.zeros(int(.16 * SR))])
    save("peacock_%d" % take, air(low(out, 2900), rng, 1.3, .55), .5)
peacock(1, 41); peacock(2, 42, .93)
def nagara(take, seed, beats):                               # war kettledrums, a pair on an elephant's back, some way off
    rng = np.random.default_rng(seed); out = np.zeros(int(4.6 * SR))
    for at, big, amp in beats:
        n = int(.95 * SR); t = np.arange(n) / SR; f0 = (58 if big else 96) * (1 + .012 * rng.standard_normal())
        f = f0 * (1 + .42 * np.exp(-t * 30)); ph = 2 * np.pi * np.cumsum(f) / SR
        x = np.sin(ph) * np.exp(-t * 5.2) + .55 * np.sin(1.59 * ph) * np.exp(-t * 9) + .30 * np.sin(2.14 * ph) * np.exp(-t * 13)
        x += .35 * low(rng.standard_normal(n), 700) * np.exp(-t * 38); i = int(at * SR); m = min(n, len(out) - i); out[i:i + m] += amp * (x * np.minimum(1, t / .003))[:m]
    save("nagara_%d" % take, air(low(out, 950), rng, 1.6, .35), .78)
nagara(1, 61, [(.02, 1, 1.0), (.60, 0, .55), (.88, 0, .6), (1.18, 1, .95), (1.78, 0, .55), (2.06, 0, .5), (2.34, 1, 1.0), (2.64, 0, .6), (2.92, 0, .55), (3.22, 1, .9), (3.52, 1, .75)])
nagara(2, 62, [(.02, 1, 1.0), (.42, 1, .7), (.86, 0, .6), (1.18, 1, .95), (1.60, 1, .7), (2.06, 0, .55), (2.34, 1, 1.0), (2.50, 0, .5), (2.68, 0, .55), (2.86, 0, .6), (3.22, 1, 1.0)])
def war_cry(take, seed, f0):                                  # two drum strokes, a conch, and men answering some way off
    rng = np.random.default_rng(seed); n = int(2.1 * SR); t = np.arange(n) / SR; out = np.zeros(n)
    for at, amp in ((.0, 1.0), (.34, .8)):
        m = n - int(at * SR); u = t[:m]; ph = 2 * np.pi * np.cumsum(56 * (1 + .45 * np.exp(-u * 28))) / SR
        out[-m:] += amp * (np.sin(ph) * np.exp(-u * 5) + .4 * np.sin(1.59 * ph) * np.exp(-u * 9)) * np.minimum(1, u / .003)
    f = ramp([(0, f0 * .86), (.16, f0), (1.1, f0 * 1.012), (1.6, f0 * .97)], n); ph = 2 * np.pi * np.cumsum(f * (1 + .004 * np.sin(2 * np.pi * 5.1 * t))) / SR
    shell = sum(np.sin(k * ph) * a for k, a in ((1, 1), (2, .42), (3, .2), (4, .08))) + .05 * low(rng.standard_normal(n), 1400)
    out += .52 * shell * ramp([(0, 0), (.12, .7), (.35, 1), (1.0, .85), (1.55, 0), (2.1, 0)], n)
    men = np.zeros(n)
    for _ in range(16):                                       # each with his own pitch, start and length: "ho"
        s = .30 + .16 * rng.random(); d = .62 + .25 * rng.random(); p0 = rng.uniform(118, 205); e = ramp([(0, 0), (s, 0), (s + .07, 1), (s + d * .6, .8), (s + d, 0), (2.2, 0)], n)
        ph = np.cumsum(p0 * (1 + .10 * np.exp(-np.maximum(0, t - s) * 5) + .012 * np.sin(2 * np.pi * rng.uniform(4, 7) * t + _))) / SR
        men += e * (np.exp(-(ph % 1) * 6) - .166) * rng.uniform(.5, 1)
    men = reson(men, 520, 3.5, 1) + reson(men, 900, 5, .7) + reson(men, 2400, 6, .12)
    out += .36 * men / np.abs(men).max(); save("war_cry_%d" % take, air(low(out, 2600), rng, 1.1, .3), .8)
war_cry(1, 71, 311)
war_cry(2, 72, 294)
