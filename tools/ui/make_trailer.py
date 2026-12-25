"""Cuts the store trailer: make_trailer.py TAKES CINEMA.mp4 OUT.mp4 [ffmpeg]
TAKES holds, for every take, NAME.mp4 (the player's own camera, HUD hidden, filmed with Godot's --write-movie at
60 frames), NAME_a.wav (the same play filmed again with the music off) and their logs with "REC start frame=N"."""
import os, re, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
T, CIN, OUT = sys.argv[1:4]
FF = sys.argv[4] if len(sys.argv) > 4 else "ffmpeg"
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../")
FONT = ROOT + "assets/ui/fonts/rozha_one.woff2"
BEAT, SR, FPS = 2 / 3, 48000, 60            # the game's duel music, 72 beats a minute, played at 90
# what, from second, beats, caption
CUT = [("cin", 0.3, 6, ""),
       ("h_ride", 0.2, 4, "Haldighati"), ("cin", 5.0, 4, ""), ("h_duel", 0.7, 6, "Haldighati"),
       ("cin", 8.5, 4, ""), ("h_rear", 1.9, 4, "Haldighati"),
       ("h_raft", 1.1, 2, "The Aravalli hills"), ("h_cry", 0.1, 4, "Dewair"),
       ("k_climb", 0.3, 2, "Kumbhalgarh"), ("h_kele", 1.5, 4, "Kumbhalgarh"), ("k_kd", 2.05, 4, "Kumbhalgarh"),
       ("h_chase", 0.9, 4, "Udaipur"), ("k_ud", 1.3, 4, "Udaipur"),
       ("h_rocks", 2.2, 2, "Chavand"), ("k_joust", 2.1, 2, "Chavand"),
       ("h_leap", 0.1, 4, "Chetak's leap"), ("cin", 14.1, 8.8, "END")]


def run(*a):
    subprocess.run([FF, "-loglevel", "error", "-y", *map(str, a)], check=True)


def sound(path, at=0.0, secs=None, tempo=None):
    cmd = [FF, "-loglevel", "error", "-ss", str(at), "-i", path] + (["-t", str(secs)] if secs else [])
    cmd += (["-af", "atempo=%f" % tempo] if tempo else []) + ["-f", "f32le", "-ac", "2", "-ar", str(SR), "-"]
    return np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, np.float32).reshape(-1, 2).copy()


def words(name, lines):
    o = Image.new("RGBA", (1920, 1080))
    for soft in (True, False):
        layer = Image.new("RGBA", o.size)
        d = ImageDraw.Draw(layer)
        for x, y, s, size, col in lines:
            d.text((x, y), s, font=ImageFont.truetype(FONT, size), fill=(15, 5, 0, 255) if soft else col, anchor="ls")
        if soft:
            layer = layer.filter(ImageFilter.GaussianBlur(7))
            o.alpha_composite(layer)
        o.alpha_composite(layer)
    o.save(name)


def start(log):
    return int(re.search(r"REC start frame=(\d+)", open(log).read()).group(1)) / FPS


total = sum(round(c[2] * BEAT * FPS) for c in CUT) / FPS
mix = np.zeros((int(total * SR) + SR, 2), np.float32)
parts, t, play = [], 0.0, 0.0
for i, (what, at, beats, cap) in enumerate(CUT):
    n = round(beats * BEAT * FPS)
    secs = n / FPS
    png, part = "%s/cut_%02d.png" % (T, i), "%s/cut_%02d.mp4" % (T, i)
    cin = what == "cin"
    if cap == "END":
        words(png, [(70, 520, "AJEYA", 160, (255, 236, 196, 255)), (74, 600, "Legends Who", 62, (255, 200, 98, 255)),
                    (74, 670, "Never Bowed", 62, (255, 200, 98, 255)), (74, 1030, "Inspired by history. Some scenes are invented.", 28, (255, 236, 196, 230))])
        over = "[1]format=rgba,fade=in:st=1.3:d=0.9:alpha=1[w];"
    else:
        words(png, [(70, 1030, "Cinematic", 32, (255, 236, 196, 220))] if cin else
              [(70, 985, cap, 60, (255, 200, 98, 255)), (72, 1030, "Game footage", 30, (255, 236, 196, 230))])
        over = "[1]format=rgba[w];"
    src, ss = (CIN, at) if cin else ("%s/%s.mp4" % (T, what), start("%s/%s.log" % (T, what)) + at + .02)
    fades = (",fade=in:st=0:d=0.5" if i == 0 else "") + (",fade=out:st=%f:d=0.7" % (secs - .7) if cap == "END" else "")
    run("-ss", ss, "-i", src, "-loop", 1, "-i", png, "-filter_complex",
        "[0]scale=1920:1080:force_original_aspect_ratio=increase,crop=1920:1080,setsar=1,fps=%d,tpad=stop_mode=clone:stop_duration=1[v];" % FPS
        + over + "[v][w]overlay=shortest=0%s,format=yuv420p[o]" % fades,
        "-map", "[o]", "-an", "-frames:v", n, "-c:v", "libx264", "-preset", "medium", "-crf", 19, part)
    parts.append(part)
    a = sound(CIN, at, secs + .12) if cin else sound("%s/%s_a.wav" % (T, what), start("%s/%s_a.log" % (T, what)) + at, secs + .12)
    e = np.ones(len(a), np.float32)                    # every cut a short blend, no clicks
    f = int(.02 * SR); g = int(.12 * SR)
    e[:f] = np.linspace(0, 1, f); e[-g:] = np.linspace(1, 0, g)
    gain = 1.0 if i == 0 or cap == "END" else (.55 if cin else 1.0)
    k = int(t * SR)
    mix[k:k + len(a)] += a[:len(mix) - k] * e[:, None] * gain
    if i == 1:
        music_in = t
    if cap == "END":
        music_out = t
    play += 0 if cin else secs
    t += secs
span = music_out - music_in
bed = None
for name in ("duel", "duel_fight"):
    m = sound(ROOT + "assets/audio/music/%s.ogg" % name, 0, (span + 4) * 1.25, 1.25)
    bed = m if bed is None else bed[:min(len(bed), len(m))] + m[:min(len(bed), len(m))]
bed = bed[:int((span + 3) * SR)]
env = np.ones(len(bed), np.float32)
env[:int(.05 * SR)] = np.linspace(0, 1, int(.05 * SR))
tail = len(bed) - int(span * SR)
env[-tail:] = np.linspace(1, 0, tail) ** 2
k = int(music_in * SR)
mix[k:k + len(bed)] += bed * env[:, None] * 1.7
mix = mix[:int(total * SR)]
mix[-int(.7 * SR):] *= np.linspace(1, 0, int(.7 * SR))[:, None]
mix.astype(np.float32).tofile(T + "/mix.f32")
open(T + "/cuts.txt", "w").write("".join("file '%s'\n" % os.path.abspath(p) for p in parts))
run("-f", "concat", "-safe", 0, "-i", T + "/cuts.txt", "-f", "f32le", "-ar", SR, "-ac", 2, "-i", T + "/mix.f32", "-c:v", "copy",
    "-af", "loudnorm=I=-15:TP=-1.5:LRA=11", "-ar", SR, "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", OUT)
print("%.1f s, %.0f%% game footage" % (total, 100 * play / total))
