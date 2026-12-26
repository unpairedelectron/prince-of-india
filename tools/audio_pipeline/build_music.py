"""Composes and records the game's music.

python -I tools/audio_pipeline/build_music.py [piece ...]      (all of them if none is named)

Needs: fluidsynth, ffmpeg, numpy, and the MuseScore_General_Full.sf2 instrument
library (Debian/Ubuntu package musescore-general-soundfont-lossless, MIT licence,
parts CC0/public domain; see documentation/AUDIO_CREDITS.md).

The tunes are original. Each piece keeps to one raga (a set of notes with its
own way of moving), over a tanpura drone, slowly, with nothing shrill in it.
Flute, sitar, harp, guitar, dulcimer and strings are recorded instruments; the
tanpura and the tabla are worked out here from how those instruments sound.
A battle piece has two layers of the same length: <name>.ogg is always there,
<name>_fight.ogg joins when blades are out (Audio.score, Audio.tension).
"""
import math, os, struct, subprocess, sys, tempfile, wave
from concurrent.futures import ThreadPoolExecutor
import numpy as np

SF2 = "/usr/share/sounds/sf2/MuseScore_General_Full.sf2"
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/audio/music")
SR = 44100
rng = np.random.default_rng(7)

# ------------------------------------------------------------------ notes

SEMI = dict(S=0, r=1, R=2, g=3, G=4, M=5, T=6, P=7, d=8, D=9, n=10, N=11)
#: how far the pure interval lies from the piano's, in cents: a drone shows up every beat between them
PURE = dict(S=0, r=12, R=4, g=16, G=-14, M=-2, T=-10, P=2, d=14, D=-16, n=-4, N=-12)


def pitch(sa, name):
    """'P' 'P,' (octave below) "P'" (octave above) -> midi note, with the cents of the pure interval."""
    o = 12 * (name.count("'") - name.count(","))
    k = name.strip("',")
    return sa + SEMI[k] + o + PURE[k] / 100


def line(sa, start, text):
    """'G:1.5 R:.5 ~S:2 -:1' -> notes; ~ glides in from the note before, - is a rest."""
    t, got = start, []
    for w in text.replace("|", " ").split():
        n, d = w.split(":")
        d = float(d)
        if n != "-":
            got.append((t, d, pitch(sa, n.lstrip("~")), n.startswith("~")))
        t += d
    return got


# ------------------------------------------------------------------ recorded instruments

def vlq(n):
    b = [n & 127]
    while n > 127:
        n >>= 7
        b.append((n & 127) | 128)
    return bytes(reversed(b))


def midi(events, bank, prog, bpm):
    """events: (beat, order, bytes)"""
    tpq = 480
    head = b"\0\xff\x51\x03" + struct.pack(">I", int(60e6 / bpm))[1:]
    for ch in range(16):
        if ch == 9:
            continue
        head += bytes([0, 0xB0 | ch, 0, bank]) + bytes([0, 0xC0 | ch, prog])
        head += bytes([0, 0xB0 | ch, 101, 0, 0, 0xB0 | ch, 100, 0, 0, 0xB0 | ch, 6, 12])      # bends reach an octave
    body, last = b"", 0
    for t, _, msg in sorted(events, key=lambda e: (round(e[0] * tpq), e[1])):
        k = max(0, round(t * tpq))
        body += vlq(k - last) + msg
        last = k
    trk = head + body + b"\0\xff\x2f\0"
    return b"MThd" + struct.pack(">IHHH", 6, 0, 1, tpq) + b"MTrk" + struct.pack(">I", len(trk)) + trk


def bend(ch, semis):
    v = int(max(0, min(16383, 8192 + semis / 12 * 8192)))
    return bytes([0xE0 | ch, v & 127, v >> 7])


CH = [c for c in range(16) if c != 9]


def play(notes, bank, prog, bpm, seconds, vel=64, sing=False, spread=.0, ring=0.0, human=.012):
    """Records one instrument. sing: a breath (swell, vibrato, glides) on every note, for flute and bowed strings."""
    ev, beat = [], 60 / bpm
    prev = None
    for i, nt in enumerate(notes):
        t, d, m, glide = nt[:4]
        v = nt[4] if len(nt) > 4 else vel
        ch = CH[i % len(CH)]
        key = int(round(m))
        off = m - key
        t0 = t + float(rng.normal(0, human)) / beat
        v = int(max(12, min(110, v + rng.normal(0, 3))))
        end = t0 + d + (ring / beat if ring else 0)
        if sing:
            end = t0 + d * .985 + .03 / beat
            fr = off + (prev - m if glide and prev is not None else -.28)
            take = (.17 if glide else .07) / beat
            for k in range(13):                                   # into the note
                f = k / 12
                e = f * f * (3 - 2 * f)
                ev.append((t0 + take * f, 1, bend(ch, fr + (off - fr) * e)))
            n = max(4, int(d * beat / .035))
            for k in range(n + 1):                                # a breath: swells, then lets go
                f = k / n
                sec = f * d * beat
                up = min(1, .45 + sec / .28)
                down = min(1, (1 - f) * d * beat / .30 + .30)
                ev.append((t0 + f * (end - t0) * .995, 2, bytes([0xB0 | ch, 11, int(118 * min(up, down) * (.90 + .10 * math.sin(math.pi * f)))])))
                if sec > .45 and d * beat > .8 and (1 - f) * d * beat > .15:
                    w = min(1, (sec - .45) / .7) * .13
                    ev.append((t0 + f * (end - t0) * .995, 3, bend(ch, off + w * math.sin(2 * math.pi * 4.8 * (sec - .45)))))
        else:
            ev.append((t0 - .001, 1, bend(ch, off + (prev - m if glide and prev is not None and abs(prev - m) <= 4 else 0))))
            if glide and prev is not None and abs(prev - m) <= 4:   # the string pulled sideways
                for k in range(1, 11):
                    f = k / 10
                    ev.append((t0 + (.05 + .16 * f) / beat, 1, bend(ch, off + (prev - m) * (1 - f * f * (3 - 2 * f)))))
        ev.append((t0, 4, bytes([0x90 | ch, key, v])))
        ev.append((end, 0, bytes([0x80 | ch, key, 0])))
        prev = m
    with tempfile.TemporaryDirectory() as tmp:
        open(tmp + "/a.mid", "wb").write(midi(ev, bank, prog, bpm))
        subprocess.run(["fluidsynth", "-ni", "-q", "-R", "0", "-C", "0", "-g", "0.5", "-r", str(SR), "-o", "synth.dynamic-sample-loading=1",
                        "-O", "s16", "-T", "wav", "-F", tmp + "/a.wav", SF2, tmp + "/a.mid"], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        with wave.open(tmp + "/a.wav") as w:
            x = np.frombuffer(w.readframes(w.getnframes()), np.int16).reshape(-1, 2).astype(np.float64) / 32768
    y = np.zeros((int(seconds * SR), 2))
    n = min(len(x), len(y))
    y[:n] = x[:n]
    return y


# ------------------------------------------------------------------ tanpura and tabla

def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def place(buf, at, snd, pan=0.0, gain=1.0):
    i = int(at * SR)
    if i >= len(buf) or i < 0:
        return
    n = min(len(snd), len(buf) - i)
    buf[i:i + n, 0] += snd[:n] * gain * math.cos((pan + 1) * math.pi / 4)
    buf[i:i + n, 1] += snd[:n] * gain * math.sin((pan + 1) * math.pi / 4)


def tanpura_string(f0, secs=5.5):
    """A long string over a curved bridge: the upper partials bloom one after another, then it all dies away."""
    t = np.arange(int(secs * SR)) / SR
    y = np.zeros_like(t)
    for n in range(1, 26):
        f = f0 * n * math.sqrt(1 + 2.0e-5 * n * n)
        if f > 4200:
            break
        bloom = .04 + .035 * n                                    # when this partial is at its loudest
        a = n ** -.85 * math.exp(-f / 2300)
        env = (1 - np.exp(-t / (bloom * .55))) * np.exp(-t / (2.1 / (1 + .035 * n)))
        y += a * env * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28))
    k = int(.35 * SR)
    y[-k:] *= np.linspace(1, 0, k) ** 2
    return y / np.abs(y).max()


def drone(sa, seconds, fifth="P", cycle=4.4):
    """fifth, Sa, Sa, low Sa, over and over, never quite even."""
    buf = np.zeros((int((seconds + 6.5) * SR), 2))               # the last strings ring on; loop() lays that over the start
    names = [fifth + ",", "S", "S", "S,"]
    bank = [[tanpura_string(hz(pitch(sa - 12, n)) * (1 + rng.normal(0, .0006))) for _ in range(2)] for n in names]
    turns = round(seconds / cycle)
    step = seconds / turns / 4                                      # whole turns, so that it loops
    for i in range(turns * 4):
        at = i * step + rng.normal(0, .012)
        place(buf, max(0, at), bank[i % 4][(i // 4) % 2], [-.35, .1, .3, -.05][i % 4], [.72, .8, .74, 1.0][i % 4] * rng.uniform(.9, 1.05))
    return buf


def tabla(stroke, sa):
    """na, tin, te (the small drum, tuned to Sa); ge, ke (the big one); dha = na + ge, dhin = tin + ge."""
    if stroke in ("dha", "dhin"):
        a, b = tabla("na" if stroke == "dha" else "tin", sa), tabla("ge", sa)
        y = np.zeros(max(len(a), len(b)))
        y[:len(a)] += a * .8
        y[:len(b)] += b
        return y
    t = np.arange(int(.9 * SR)) / SR
    f = hz(sa)
    y = np.zeros_like(t)
    if stroke in ("na", "tin"):                                       # its loaded skin rings in whole-number partials
        for n, a, d in ((1, .30 if stroke == "na" else .9, .34), (2, .9 if stroke == "na" else .5, .30), (3, .55 if stroke == "na" else .22, .20), (4, .22, .12), (5, .10, .08)):
            y += a * np.exp(-t / d) * np.sin(2 * np.pi * f * n * t)
        k = int(.006 * SR)
        y[:k] += np.convolve(rng.normal(0, 1, k), np.ones(9) / 9, "same") * np.linspace(1, 0, k) * .5
    elif stroke == "te":
        k = int(.05 * SR)
        z = np.convolve(rng.normal(0, 1, k), np.ones(14) / 14, "same") * np.exp(-np.arange(k) / (.010 * SR))
        y[:k] += z * 1.3
        y += .25 * np.exp(-t / .03) * np.sin(2 * np.pi * f * 1.5 * t)
    elif stroke == "ge":                                              # the heel of the hand slides and the pitch rises
        fr = 74 + 34 * (1 - np.exp(-t / .10))
        y += np.exp(-t / .30) * np.sin(2 * np.pi * np.cumsum(fr) / SR)
        y += .22 * np.exp(-t / .09) * np.sin(4 * np.pi * np.cumsum(fr) / SR)
    elif stroke == "ke":
        k = int(.06 * SR)
        z = np.convolve(rng.normal(0, 1, k), np.ones(40) / 40, "same") * np.exp(-np.arange(k) / (.014 * SR))
        y[:k] += z * 2.0
    y[:44] *= np.linspace(0, 1, 44)
    return y * np.minimum(1, (len(t) - np.arange(len(t))) / 4000)


def drums(sa, bpm, bars, pattern, seconds, swing=.0, level=lambda bar: 1.0, per_bar=8):
    """pattern: one bar, or several, of strokes; '-' rests; capitals are leaned on."""
    buf = np.zeros((int(seconds * SR), 2))
    rows = [p.split() for p in pattern]
    kit = {}
    for bar in range(bars):
        row = rows[bar % len(rows)]
        for i, st in enumerate(row):
            if st == "-":
                continue
            name = st.lower()
            if name not in kit:
                kit[name] = [tabla(name, sa) for _ in range(3)]
            at = (bar * 4 + (i + (swing if i % 2 else 0)) * 4 / len(row)) * 60 / bpm + rng.normal(0, .004)
            g = (1.0 if st[0].isupper() else .62) * level(bar) * rng.uniform(.88, 1.05)
            place(buf, max(0, at), kit[name][(bar + i) % 3], -.12 if name in ("ge", "ke") else .16, g)
    return buf


# ------------------------------------------------------------------ the desk

def curve(x, gain_db):
    """gain_db(f) applied to the whole recording."""
    size = 1 << (len(x) + SR // 4).bit_length()
    X = np.fft.rfft(x, size, axis=0)
    f = np.fft.rfftfreq(size, 1 / SR)
    return np.fft.irfft(X * (10 ** (gain_db(f) / 20))[:, None], size, axis=0)[:len(x)]


def eq(x, low=30, high=9000, dip=0.0):
    """Rolls off below `low` and above `high`; `dip` dB out of 2-5 kHz, where the ear tires."""
    def g(f):
        f = np.maximum(f, 1)
        return -10 * np.log10(1 + (low / f) ** 4) - 10 * np.log10(1 + (f / high) ** 4) - dip * np.exp(-(np.log2(f / 3200) / .8) ** 2)
    return curve(x, g)


_hall = None


def hall():
    """A stone hall, dark and long."""
    global _hall
    if _hall is None:
        n = int(3.6 * SR)
        t = np.arange(n) / SR
        h = np.zeros((n, 2))
        F = np.fft.rfftfreq(n, 1 / SR)
        for c in range(2):
            for lo, hi, rt in ((60, 300, 2.9), (300, 1200, 2.6), (1200, 3000, 1.9), (3000, 6000, 1.1)):
                N = np.fft.rfft(rng.normal(0, 1, n))
                N *= np.exp(-((np.log2(np.maximum(F, 1) / math.sqrt(lo * hi))) / (math.log2(hi / lo) * .6)) ** 4)
                h[:, c] += np.fft.irfft(N, n) * 10 ** (-3 * t / rt)
        h *= np.minimum(1, t / .035)[:, None]
        _hall = h / np.sqrt((h ** 2).sum(axis=0))
    return _hall


def reverb(x, wet):
    h = hall()
    n = len(x) + len(h)
    size = 1 << (n - 1).bit_length()
    y = np.fft.irfft(np.fft.rfft(x, size, axis=0) * np.fft.rfft(h, size, axis=0), size, axis=0)[:n]
    y *= wet
    y[:len(x)] += x
    return y


def level(x, db):
    """Sets how loud its louder parts are."""
    k = int(.1 * SR)
    p = (x ** 2).mean(axis=1)[:len(x) // k * k].reshape(-1, k).mean(axis=1)
    r = np.sqrt(np.convolve(p, np.ones(4) / 4, "same"))
    ref = np.percentile(r[r > r.max() * .05], 80) if r.max() > 0 else 1
    return x * (10 ** (db / 20) / max(ref, 1e-9))


def loop(x, seconds):
    """What rings on past the end is laid over the beginning."""
    n = int(round(seconds * SR))
    y = x[:n].copy()
    tail = x[n:n * 2]
    y[:len(tail)] += tail
    return y


def loudness(path):
    r = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af", "ebur128=peak=true", "-f", "null", "-"], capture_output=True, text=True).stderr
    tail = r[r.rindex("Summary"):]
    pick = lambda k: float(tail.split(k)[1].split()[0])
    return pick("I:"), pick("Peak:")


def master(name, x, lufs):
    x = eq(x, 32, 8500)
    os.makedirs(OUT, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        def save(p, y):
            with wave.open(p, "wb") as w:
                w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
                w.writeframes((np.clip(y, -1, 1) * 32767).astype(np.int16).tobytes())
        y = x / np.abs(x).max() * .5
        save(tmp + "/a.wav", y)
        i, _ = loudness(tmp + "/a.wav")
        y = y * 10 ** ((lufs - i) / 20)
        over = np.abs(y).max()
        if over > .7:                                                # round off the few highest peaks
            y = np.where(np.abs(y) > .55, np.sign(y) * (.55 + .30 * np.tanh((np.abs(y) - .55) / .30)), y)
        # half the sample rate: nothing is left above 9 kHz, and the files are 40% smaller.
        # Done on the whole loop at once, so the end still meets the beginning.
        Y = np.fft.rfft(y, axis=0)
        n = len(y) // 2
        with wave.open(tmp + "/b.wav", "wb") as w:
            w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR // 2)
            w.writeframes((np.clip(np.fft.irfft(Y[:n // 2 + 1], n, axis=0) / 2, -1, 1) * 32767).astype(np.int16).tobytes())
        path = os.path.join(OUT, name + ".ogg")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp + "/b.wav", "-c:a", "libvorbis", "-q:a", "3.5", path], check=True)
    i, p = loudness(path)
    print("%-22s %5.1f s  %6.1f LUFS  peak %5.1f dB  %4d kB" % (name, len(x) / SR, i, p, os.path.getsize(path) // 1024), flush=True)


FLUTE, SITAR, HARP, GUITAR, DULCIMER, STRINGS = (0, 73), (0, 104), (0, 46), (0, 24), (0, 15), (0, 49)
CELLI, VIOLAS, BASSES, CELLI_SHORT, CELLI_PLUCK = (40, 49), (30, 49), (50, 49), (40, 48), (40, 45)
TAIKO, BIG_DRUM = (0, 116), (8, 116)


class Piece:
    def __init__(self, name, sa, bpm, bars, fifth="P"):
        self.name, self.sa, self.bpm, self.bars, self.fifth = name, sa, bpm, bars, fifth
        self.secs = bars * 4 * 60 / bpm
        self.room = self.secs + 7
        self.parts = {"": [], "_fight": []}

    def add(self, notes, ins, db, layer="", pan=0.0, wet=.35, low=60, high=6500, dip=0.0, **kw):
        self.parts[layer].append((notes, ins, db, pan, wet, low, high, dip, kw))

    def made(self, snd, db, layer="", wet=.25, low=35, high=5000, dip=0.0):
        self.parts[layer].append((snd, None, db, 0.0, wet, low, high, dip, {}))

    def bar(self, b, text, octave=0):
        """The bars are counted from 1."""
        return line(self.sa + 12 * octave, (b - 1) * 4, text)

    def pad(self, chords, octave=0, each=2, first=1, vel=52):
        """chords: 'S P G' per `each` bars"""
        got = []
        for i, c in enumerate(chords):
            if c:
                for n in c.split():
                    got.append(((first - 1 + i * each) * 4, each * 4 * 1.02, pitch(self.sa + 12 * octave, n), False, vel))
        return got

    def pick(self, shapes, octave=0, step=.5, bars=None, first=1, vel=46, lean=8):
        """A plucked figure: one shape a bar, repeated in turn."""
        got = []
        for b in range(first - 1, bars or self.bars):
            s = shapes[(b - first + 1) % len(shapes)].split()
            for i, n in enumerate(s):
                if n != "-":
                    got.append((b * 4 + i * step, step * 2, pitch(self.sa + 12 * octave, n), False, vel + (lean if i == 0 else 0) - 3 * (i % 2)))
        return got

    def beat(self, rows, key, vel, first=1, bars=None):
        """A big drum: 'X - x -' a bar."""
        got = []
        for b in range(first - 1, bars or self.bars):
            r = rows[b % len(rows)].split()
            for i, c in enumerate(r):
                if c != "-":
                    got.append((b * 4 + i * 4 / len(r), 1.5, key, False, vel if c == "X" else vel - 16))
        return got

    def record(self, lufs, fight_lufs=None):
        for lay, loud in (("", lufs), ("_fight", fight_lufs)):
            if not self.parts[lay]:
                continue

            def one(p):
                notes, ins, db, pan, wet, low, high, dip, kw = p
                x = notes if ins is None else play(notes, *ins, self.bpm, self.room, **kw)
                x = eq(x, low, high, dip)
                if pan:
                    m = x.mean(axis=1)
                    x = np.stack([m * math.cos((pan + 1) * math.pi / 4), m * math.sin((pan + 1) * math.pi / 4)], 1) * 1.2 + x * .25
                return reverb(level(x, db), wet)
            with ThreadPoolExecutor(4) as ex:
                got = list(ex.map(one, self.parts[lay]))
            mix = np.zeros((max(len(g) for g in got), 2))
            for g in got:
                mix[:len(g)] += g
            master(self.name + lay, loop(mix, self.secs), loud)


# ------------------------------------------------------------------ the pieces

def mewar():
    """The menu and the map. Bhoopali: S R G P D, the evening, at rest."""
    p = Piece("mewar", 62, 60, 28)
    p.made(drone(p.sa, p.secs), -25, wet=.3, high=3200)
    p.add(p.pick(["S, P, S R G R S P,", "S, P, S G P G S P,", "D,, G, S R G R S G,", "P,, R, P, R G R P, R,"], step=.5, vel=44), HARP, -27, pan=-.25, wet=.45, high=4500, ring=.8)
    p.add(p.pad(["S P", "S G", "D, G", "P, R", "S P", "D, S", "P, R", "S P", "S G", "D, G", "P, R", "S G", "D, S", "S P"]), STRINGS, -29, wet=.5, high=3200, human=.03)
    p.add(p.pad(["S,", "S,", "D,,", "P,,", "S,", "D,,", "P,,", "S,", "S,", "D,,", "P,,", "S,", "D,,", "S,"]), CELLI, -30, pan=.2, wet=.4, high=2000, human=.03)
    tune = (p.bar(5, "G:1.5 R:.5 ~S:2 | R:1 G:1 ~P:2 | G:1 P:.5 D:.5 ~P:2 | G:1 ~R:1 S:2 |"
                     "S:1 R:1 G:1 P:1 | ~D:3 P:1 | P:.5 G:.5 R:1 ~G:2 | R:1 ~S:3")
            + p.bar(19, "P:1 D:1 ~S':2 | S':1 R':1 ~G':2 | R':1 ~S':1 D:2 | S':.5 D:.5 P:1 ~G:2 |"
                        "R:1 G:1 P:1 D:1 | ~P:1 G:1 ~R:2 | S:4"))
    p.add(tune, FLUTE, -23, pan=.08, wet=.55, high=3600, dip=3, vel=66, sing=True)
    p.add(p.bar(13, "S':1 D:.5 P:.5 ~G:2 | G:.5 P:.5 D:1 ~P:2 | G:.5 R:.5 ~S:1 R:.5 G:.5 P:1 | ~G:1 R:1 S:2 | -:4 | G:1 ~P:1 D:2"),
          SITAR, -27, pan=.3, wet=.45, high=3400, dip=4, vel=56, ring=1.2)
    p.record(-21)


def ghati():
    """Haldighati. Madhmad Sarang: S R M P n, the raga of midday; the song of open country."""
    p = Piece("ghati", 62, 84, 32)
    p.made(drone(p.sa, p.secs), -26, wet=.25, high=3000)
    p.add(p.pick(["S, P, S P, R P, S P,", "S, P, S P, M P, R P,", "n,, M, n, M, R M, n, M,", "P,, R, P, R, n, R, P, R,"], step=.5, vel=46), GUITAR, -26, pan=-.3, wet=.35, high=3600, ring=.5)
    p.add(p.pad(["S P", "S P", "n, M", "P, R"] * 4), STRINGS, -31, wet=.5, high=2800, human=.03)
    p.add(p.pad(["S,", "S,", "n,,", "P,,"] * 4), CELLI, -29, wet=.4, high=1800, human=.03)
    p.add(p.bar(3, "R:1 M:1 ~P:2 | n:1 P:1 ~M:1 R:1 | S:1 R:1 ~M:2 | R:1 ~S:3")
          + p.bar(11, "P:1 n:1 ~S':2 | S':.5 n:.5 P:1 ~M:2 | R:1 M:1 P:1 ~n:1 | P:4")
          + p.bar(19, "M:1 P:1 n:1 S':1 | ~R':3 S':1 | n:1 ~P:1 M:1 R:1 | ~S:4")
          + p.bar(27, "R:2 ~M:2 | P:1 M:1 ~R:2 | S:4"), FLUTE, -25, pan=.1, wet=.5, high=3400, dip=3, vel=62, sing=True)
    f = "_fight"
    p.made(drums(p.sa, 84, 32, ["Dha ge na ti na ke Dhin na", "Dha ge na ti na ke Dhin na", "Dha ge na ti na ke Dhin na", "Dha te na ge Dhin na ge ke"], p.room), -24, f, wet=.2, high=3600, dip=3)
    p.add(p.beat(["X - - x - - X -", "X - - x - x X -"], 41, 74), TAIKO, -23, f, wet=.35, low=38, high=900)
    p.add(p.pick(["S, S, P, S, S, P, S, R,", "S, S, P, S, M, P, S, R,", "n,, n,, M, n,, n,, M, n,, S,", "P,, P,, R, P,, P,, R, n,, R,"], step=.5, vel=62), CELLI_SHORT, -27, f, pan=.2, wet=.3, high=1900, human=.008)
    p.add(p.pad(["S P", "S P", "n, M", "P, R"] * 4, octave=0, vel=58), VIOLAS, -31, f, pan=-.2, wet=.45, high=2400, human=.03)
    p.record(-22, -23)


def dawn():
    """Dewair. Durga: S R M P D, no shadow in it; the sitar walks and the flute answers."""
    p = Piece("dawn", 60, 80, 32)
    p.made(drone(p.sa, p.secs, "M"), -26, wet=.25, high=3000)
    p.add(p.pick(["S, M, S R M R S M,", "S, M, S R P M R S", "D,, M, D, S R S D, M,", "P,, R, P, D, R D, P, R,"], step=.5, vel=44), HARP, -27, pan=-.28, wet=.42, high=4200, ring=.7)
    p.add(p.pad(["S M", "S P", "D, M", "P, R"] * 4), STRINGS, -31, wet=.5, high=2800, human=.03)
    p.add(p.pad(["S,", "S,", "D,,", "P,,"] * 4), CELLI, -29, wet=.4, high=1800, human=.03)
    p.add(p.bar(3, "S:.5 R:.5 ~M:1 R:.5 M:.5 ~P:1 | M:.5 P:.5 ~D:1 P:2 | M:.5 P:.5 M:.5 R:.5 ~S:2")
          + p.bar(11, "P:.5 D:.5 ~S':1 D:.5 S':.5 R':1 | ~S':1 D:.5 P:.5 ~M:2 | R:.5 M:.5 P:.5 D:.5 ~P:2")
          + p.bar(19, "M:1 ~R:.5 S:.5 R:2 | M:.5 P:.5 D:1 ~P:2")
          + p.bar(27, "S':1 ~D:1 P:.5 M:.5 R:1 | ~M:1 R:1 S:2"), SITAR, -26, pan=.25, wet=.4, high=3400, dip=4, vel=58, ring=1.0)
    p.add(p.bar(7, "P:1 D:1 ~S':2 | D:1 P:1 ~M:2 | R:4")
          + p.bar(15, "R:1 M:1 ~P:2 | D:1.5 P:.5 ~M:2 | R:1 ~S:3")
          + p.bar(23, "S':2 R':1 ~S':1 | D:2 ~P:2 | M:1 R:1 ~S:2"), FLUTE, -26, pan=-.05, wet=.55, high=3400, dip=3, vel=60, sing=True)
    f = "_fight"
    p.made(drums(p.sa, 80, 32, ["Dha - te te Dha ge Na ke", "Dha - te te Dha ge Dhin na", "Dha - te te Dha ge Na ke", "Dha ge na Dha ge na Dhin na"], p.room), -24, f, wet=.2, high=3600, dip=3)
    p.add(p.beat(["X - x - X - - x", "X - x - X - x -"], 40, 74), TAIKO, -23, f, wet=.35, low=38, high=900)
    p.add(p.pick(["S, - S, M, - S, P, M,", "S, - S, P, - S, M, R,", "D,, - D,, M, - D,, S, M,", "P,, - P,, R, - P,, D,, R,"], step=.5, vel=62), CELLI_SHORT, -27, f, pan=.2, wet=.3, high=1900, human=.008)
    p.add(p.pad(["S M", "S P", "D, M", "P, R"] * 4, vel=58), VIOLAS, -31, f, pan=-.2, wet=.45, high=2400, human=.03)
    p.record(-22, -23)


def varsha():
    """The Aravalli hills in the rains. Desh: S R M P N going up, n D P M G R coming down; the raga of the monsoon night."""
    p = Piece("varsha", 58, 66, 28)
    p.made(drone(p.sa, p.secs), -25, wet=.32, high=2800)
    p.add(p.pick(["S P - R P - S P", "S P - R M - R P", "P, R - M P - R M", "S P - G R - S -", "S P - R P - S P", "D, S - R M - D, S", "P, R - M R - N, R", "S P - R S - P, -"],
                 octave=0, step=.5, vel=42), HARP, -27, pan=-.28, wet=.5, high=3800, ring=1.0)
    p.add(p.pad(["S P", "S P", "P, R", "R M", "S P", "D, M", "P, R", "S P", "P, R", "S G", "D, M", "P, R", "N, R", "S P"]), STRINGS, -30, wet=.55, high=2600, human=.03)
    p.add(p.pad(["S,", "S,", "P,,", "R,", "S,", "D,,", "P,,", "S,", "P,,", "S,", "D,,", "P,,", "P,,", "S,"]), CELLI, -29, pan=.15, wet=.42, high=1700, human=.03)
    p.add(p.bar(3, "R:1 M:1 ~P:2 | N:1 ~S':3 | R':.5 S':.5 n:1 ~D:.5 P:1.5 | M:.5 G:.5 ~R:3 | -:2 G:.5 N,:.5 ~S:1 | S:3 -:1")
          + p.bar(13, "M:.5 P:.5 N:1 ~S':2 | R':1.5 S':.5 ~n:1 D:1 | P:2 D:.5 M:.5 G:.5 ~R:.5 | R:1 M:.5 G:.5 ~R:2 | N,:1 ~S:3")
          + p.bar(22, "P:1 n:.5 D:.5 ~P:2 | M:.5 P:.5 M:.5 G:.5 ~R:2 | G:.5 R:.5 G:.5 N,:.5 ~S:2 | S:4"), FLUTE, -23, pan=.06, wet=.6, high=3200, dip=3, vel=62, sing=True)
    p.add(p.bar(9, "R:.5 M:.5 P:.5 N:.5 ~S':2 | n:.5 D:.5 P:1 ~M:.5 G:.5 R:1 | R:.5 G:.5 ~N,:1 S:2")
          + p.bar(18, "S:.5 R:.5 M:.5 P:.5 ~N:2 | S':1 n:.5 D:.5 ~P:2 | M:.5 G:.5 ~R:3"), SITAR, -27, pan=.3, wet=.5, high=3000, dip=4, vel=54, ring=1.3)
    f = "_fight"
    p.made(drums(p.sa, 66, 28, ["Dha - ge na Dhin - na ge", "Dha - ge na Dhin - na ge", "Dha - ge na Dhin - na ge", "Dha ge na te Dhin - ge na"], p.room), -24, f, wet=.24, high=3200, dip=3)
    p.add(p.beat(["X - - x X - x -", "X - - x X - x x"], 38, 74), TAIKO, -23, f, wet=.4, low=36, high=800)
    p.add(p.pick(["S, S, P, S, S, P, R, S,", "S, S, P, S, R, P, R, S,", "P,, P,, R, P,, P,, R, M, R,", "R, R, M, R, R, M, P, M,", "S, S, P, S, S, P, R, S,", "D,, D,, M, D,, D,, M, R, D,,", "P,, P,, R, P,, P,, R, N,, P,,"], step=.5, vel=60), CELLI_SHORT, -27, f, pan=.2, wet=.32, high=1700, human=.008)
    p.add(p.pad(["S P", "S P", "P, R", "R M", "S P", "D, M", "P, R"] * 2, vel=56), VIOLAS, -31, f, pan=-.2, wet=.45, high=2200, human=.03)
    p.record(-22, -23)


def raat():
    """Kumbhalgarh by night. Bageshri: S g M D n, with P and R only touched coming down; late night, patient and warm."""
    p = Piece("raat", 57, 60, 28, "M")
    p.made(drone(p.sa, p.secs, "M"), -25, wet=.34, high=2600)
    p.add(p.pick(["S M - D S' - D M", "S M - g M - g S", "D, S - g M - g S", "n, S - M D - M g"], step=.5, vel=40), HARP, -28, pan=-.26, wet=.52, high=3600, ring=1.1)
    p.add(p.pad(["S M", "S g", "D, M", "n, M", "S M", "D, g", "n, M"] * 2, vel=50), STRINGS, -30, wet=.55, high=2400, human=.03)
    p.add(p.pad(["S,", "S,", "D,,", "n,,", "S,", "D,,", "n,,"] * 2), CELLI, -29, pan=.12, wet=.42, high=1600, human=.03)
    p.add(p.bar(3, "g:1 M:1 ~D:2 | n:1 ~D:1 M:2 | g:1.5 M:.5 ~g:1 R:.5 S:.5 | S:4")
          + p.bar(13, "M:1 D:1 ~n:2 | S':2 n:1 ~D:1 | M:1 P:.5 D:.5 ~M:1 g:1 | g:1 R:.5 ~S:2.5")
          + p.bar(22, "D,:1 n,:1 ~S:2 | g:1 M:1 ~g:1 R:1 | ~S:4"), FLUTE, -23, pan=.05, wet=.62, high=3000, dip=3, vel=60, sing=True)
    p.add(p.bar(8, "M:1 ~g:1 S:2 | n,:1 S:.5 g:.5 ~M:2 | D:1 ~M:1 g:1 S:1")
          + p.bar(18, "S:.5 g:.5 M:1 ~D:2 | n:.5 D:.5 M:1 ~g:2 | R:.5 ~S:3.5"), SITAR, -28, pan=.3, wet=.5, high=2800, dip=4, vel=52, ring=1.4)
    f = "_fight"
    p.made(drums(p.sa, 60, 28, ["Dha - ge na Dhin - na ge", "Dha - ge na Dhin - ge na", "Dha - ge na Dhin - na ge", "Dha ge na te Dhin - na -"], p.room), -25, f, wet=.26, high=3000, dip=3)
    p.add(p.beat(["X - - x X - - -", "X - - x X - x -"], 38, 72), TAIKO, -24, f, wet=.42, low=36, high=750)
    p.add(p.pick(["S, - S, M, S, - g, M,", "S, - S, g, S, - M, g,", "D,, - D,, M, D,, - g, M,", "n,, - n,, M, n,, - D, M,"], step=.5, vel=56), CELLI_SHORT, -28, f, pan=.2, wet=.34, high=1600, human=.01)
    p.add(p.pad(["S M", "S g", "D, M", "n, M", "S M", "D, g", "n, M"] * 2, vel=54), VIOLAS, -32, f, pan=-.2, wet=.48, high=2000, human=.03)
    p.record(-22.5, -23.5)


def sanjh():
    """Udaipur at evening. Yaman: N, R G T D N S', its fourth raised, Sa and Pa often passed over; the hour when lamps are lit."""
    p = Piece("sanjh", 59, 63, 28)
    p.made(drone(p.sa, p.secs), -25, wet=.34, high=2700)
    p.add(p.pick(["S P - R G R - S", "S P - G R - G P", "N, R - G D - P G", "D, R - G P - R G", "S P - R G R - S", "P, R - N, R - G R", "D, G - R N, - R S"], octave=0, step=.5, vel=42), HARP, -27, pan=-.28, wet=.5, high=3700, ring=1.1)
    p.add(p.pad(["S G", "S P", "N, G", "D, G", "S G", "P, R", "N, R"] * 4, vel=52), STRINGS, -30, wet=.55, high=2600, human=.03)
    p.add(p.pad(["S,", "S,", "P,,", "D,,", "S,", "P,,", "P,,"] * 4), CELLI, -29, pan=.14, wet=.42, high=1700, human=.03)
    p.add(p.bar(3, "N,:1 R:1 ~G:2 | G:.5 T:.5 ~D:1 P:2 | T:.5 P:.5 ~G:1 R:2 | N,:.5 R:.5 ~S:3")
          + p.bar(13, "G:1 T:.5 D:.5 ~N:2 | D:.5 N:.5 ~S':3 | N:.5 D:.5 P:1 ~T:.5 G:1.5 | R:.5 G:.5 ~R:1 S:2")
          + p.bar(22, "S':1 N:.5 D:.5 ~P:2 | T:.5 P:.5 G:.5 R:.5 ~G:2 | R:1 N,:.5 R:.5 ~S:2 | S:4"), FLUTE, -23, pan=.06, wet=.62, high=3100, dip=3, vel=60, sing=True)
    p.add(p.bar(8, "G:.5 R:.5 ~G:1 P:2 | D:.5 P:.5 T:.5 G:.5 ~R:2 | N,:.5 R:.5 G:.5 R:.5 ~S:2 | -:2 P:1 ~G:1")
          + p.bar(18, "N,:.5 R:.5 G:.5 T:.5 ~P:2 | D:.5 N:.5 D:.5 P:.5 ~G:2 | G:.5 R:.5 ~S:3"), SITAR, -27, pan=.3, wet=.5, high=2900, dip=4, vel=54, ring=1.3)
    f = "_fight"
    p.made(drums(p.sa, 63, 28, ["Dha - ge na Dhin - na ge", "Dha - ge na Dhin - na ke", "Dha - ge na Dhin - na ge", "Dha ge na te Dhin - ge na"], p.room), -24, f, wet=.25, high=3100, dip=3)
    p.add(p.beat(["X - - x X - x -", "X - - x X - x x"], 38, 73), TAIKO, -23, f, wet=.4, low=36, high=800)
    p.add(p.pick(["S, S, P, S, S, G, R, S,", "S, S, P, S, G, P, G, R,", "N,, N,, G, N,, N,, R, G, R,", "D,, D,, R, D,, D,, G, R, D,,", "S, S, P, S, S, G, R, S,", "P,, P,, R, P,, P,, G, R, P,,", "P,, P,, R, P,, N,, R, N,, P,,"], step=.5, vel=58), CELLI_SHORT, -27, f, pan=.2, wet=.32, high=1700, human=.009)
    p.add(p.pad(["S G", "S P", "N, G", "D, G", "S G", "P, R", "N, R"] * 4, vel=55), VIOLAS, -31, f, pan=-.2, wet=.46, high=2100, human=.03)
    p.record(-22, -23)


def duel():
    """One man against another. Malkauns: S g M d n, midnight, deep and steady. The second layer comes as he weakens."""
    p = Piece("duel", 60, 72, 28, "M")
    p.made(drone(p.sa, p.secs, "M"), -25, wet=.3, high=2600)
    p.add(p.pad(["S M", "S g", "d, M", "n, M", "S M", "d, g", "n, M"] * 2, vel=54), CELLI, -26, pan=-.15, wet=.45, high=1900, human=.03)
    p.add(p.pad(["S,", "S,", "d,,", "n,,", "S,", "d,,", "n,,"] * 2, vel=54), BASSES, -29, wet=.35, high=900, human=.03)
    p.add(p.beat(["X - - - x - - -", "X - - - x - x -"], 38, 70), BIG_DRUM, -25, wet=.45, low=32, high=600)
    p.add(p.bar(3, "S:1 ~g:1 M:2 | g:1 ~S:3 | -:4 | n,:1 S:1 ~g:2 | S:4")
          + p.bar(11, "M:1 ~d:1 n:2 | d:1 ~M:3 | g:1 M:1 ~g:1 S:1 | n,:1 ~S:3")
          + p.bar(19, "g:1 M:1 ~d:2 | M:1 ~g:1 S:2 | d,:1 n,:1 ~S:2")
          + p.bar(25, "M:1.5 g:.5 ~S:2 | S:4"), SITAR, -26, pan=.2, wet=.45, high=2800, dip=4, vel=56, ring=1.4)
    f = "_fight"
    p.made(drums(p.sa, 72, 28, ["Dha - ge na Dhin - na ke", "Dha ge na te Dhin - ge na"], p.room), -24, f, wet=.22, high=3200, dip=3)
    p.add(p.beat(["X - x - X - x x", "X - x - X x X -"], 41, 76), TAIKO, -23, f, wet=.35, low=36, high=800)
    p.add(p.pick(["S, S, g, S, S, M, g, S,", "S, S, g, S, M, g, S, n,,", "d,, d,, M, d,, d,, M, g, d,,", "n,, n,, M, n,, n,, d, M, n,,"], step=.5, vel=60), CELLI_SHORT, -27, f, pan=.2, wet=.3, high=1700, human=.008)
    p.record(-22, -23)


def farewell():
    """Chetak, and the end of a day. Shivaranjani: S R g P D."""
    p = Piece("farewell", 62, 54, 18)
    p.made(drone(p.sa, p.secs), -27, wet=.3, high=2800)
    p.add(p.pick(["S, P, S g P g S P,", "D,, g, S R g R S g,", "P,, R, P, R g R P, R,", "S, P, S R g R S P,"], step=.5, vel=40), HARP, -28, pan=-.25, wet=.5, high=3800, ring=1.0)
    p.add(p.pad(["S P", "D, g", "P, R", "S g", "S P", "D, g", "P, R", "S P", "S P"], vel=50), STRINGS, -28, wet=.55, high=2600, human=.03)
    p.add(p.bar(3, "P:1 D:1 ~S':2 | S':.5 D:.5 P:1 ~g:2 | R:1 g:1 ~P:1 g:1 | ~R:1 S:3 |"
                   "-:4 | S':1 R':1 ~g':2 | R':1 ~S':1 D:2 | P:1 D:.5 P:.5 ~g:2 | R:1 g:.5 R:.5 ~S:2 | -:2 D,:1 S:1 | R:1 ~g:1 R:2 | ~S:4"),
          FLUTE, -23, pan=.05, wet=.6, high=3300, dip=3, vel=62, sing=True)
    p.record(-22)


def virasat():
    """What a son inherits. The battle layer over farewell.ogg: his father's tune, now with the drums under it."""
    p = Piece("virasat", 62, 54, 18)
    f = "_fight"
    p.made(drums(p.sa, 54, 18, ["Dha - te te Dhin - na ge", "Dha ge na te Dhin - te na"], p.room), -24, f, wet=.24, high=3100, dip=3)
    p.add(p.beat(["X - - x X - x -", "X - x - X - x x"], 38, 74), TAIKO, -23, f, wet=.38, low=36, high=800)
    p.add(p.pick(["S, S, P, S, g, S, P, S,", "D,, D,, g, D,, S, D,, g, D,,", "P,, P,, R, P,, g, P,, R, P,,", "S, S, P, S, g, R, P, R,"], step=.5, vel=58), CELLI_SHORT, -27, f, pan=.2, wet=.32, high=1700, human=.009)
    p.add(p.pad(["S P", "D, g", "P, R", "S g", "S P", "D, g", "P, R", "S P", "S P"], vel=56), VIOLAS, -30, f, pan=-.2, wet=.46, high=2100, human=.03)
    p.record(-22, -23)


ALL = dict(virasat=virasat, mewar=mewar, ghati=ghati, dawn=dawn, varsha=varsha, raat=raat, sanjh=sanjh, duel=duel, farewell=farewell)
if __name__ == "__main__":
    for n in sys.argv[1:] or ALL:
        rng = np.random.default_rng(sum(map(ord, n)))
        ALL[n]()
