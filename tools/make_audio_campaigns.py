"""Placeholder audio for the hero campaigns (run: python3 tools/make_audio_campaigns.py <project root>).
Same style as tools/make_assets.py: synthesised, 22.05 kHz mono WAV."""
import numpy as np, wave, os, sys
root = sys.argv[1]
SR = 22050
rng = np.random.default_rng(11)
def save(path, x):
    x = np.clip(x, -1, 1)
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32000).astype('<i2').tobytes())
def t(d): return np.linspace(0, d, int(SR * d), endpoint=False)
def env(n, a=0.005, r=0.1):
    tt = np.arange(n) / SR
    return np.minimum(1, tt / a) * np.exp(-tt / r)
def noise(d): return rng.uniform(-1, 1, int(SR * d))
def lp(x, k=8): return np.convolve(x, np.ones(k) / k, mode='same')
def tone(f, d, r=0.2, a=0.005):
    tt = t(d); return np.sin(2 * np.pi * f * tt) * env(len(tt), a, r)
sfx = os.path.join(root, 'assets/audio/sfx'); mus = os.path.join(root, 'assets/audio/music')
save(os.path.join(sfx, 'spike.wav'), (lp(noise(0.18), 3) * env(int(SR * 0.18), 0.001, 0.03) * 0.6 + tone(1800, 0.18, 0.04) * 0.3))
save(os.path.join(sfx, 'musket.wav'), lp(noise(0.5), 4) * env(int(SR * 0.5), 0.001, 0.07) * 0.95 + tone(90, 0.5, 0.1) * 0.5)
save(os.path.join(sfx, 'cannon.wav'), lp(noise(1.0), 14) * env(int(SR * 1.0), 0.001, 0.22) * 1.0 + tone(55, 1.0, 0.3) * 0.7)

def pluck(f, d, r=0.5):
    tt = t(d)
    return (np.sin(2 * np.pi * f * tt) + 0.5 * np.sin(4 * np.pi * f * tt) + 0.25 * np.sin(6 * np.pi * f * tt)) * env(len(tt), 0.003, r) / 1.75
def drum(d=0.18, f=90): return (tone(f, d, 0.06) + lp(noise(d), 10) * env(int(SR * d), 0.001, 0.03) * 0.5)
def place(out, x, at):
    i = int(at * SR); n = min(len(x), len(out) - i)
    if n > 0: out[i:i + n] += x[:n]
# music: see tools/audio_pipeline/build_music.py
r = lp(noise(8.0), 3) * 0.22 + lp(noise(8.0), 40) * 0.5
fade = int(SR * 0.3); r[:fade] *= np.linspace(0, 1, fade); r[-fade:] *= np.linspace(1, 0, fade)
save(os.path.join(mus, 'rain.wav'), r)
print("ok")
