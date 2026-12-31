#!/usr/bin/env python3
"""Synthesises every sound in the game, including the music loop.

Usage: python3 tools/make_audio.py   (needs numpy, and ffmpeg for the .ogg)
"""
import os
import subprocess
import wave

import numpy as np

SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
rng = np.random.default_rng(11)


def t(d):
    return np.arange(int(SR * d)) / SR


def noise(d):
    return rng.uniform(-1, 1, int(SR * d))


def lp(x, hz):
    """One-pole-ish low pass done in the frequency domain."""
    f = np.fft.rfftfreq(len(x), 1 / SR)
    h = np.broadcast_to(np.asarray(hz, float), f.shape)
    return np.fft.irfft(np.fft.rfft(x) / np.sqrt(1 + (f / h) ** 4), len(x))


def hp(x, hz):
    return x - lp(x, hz)


def sweep(d, a, b, k=4.0):
    f = b + (a - b) * np.exp(-t(d) * k / d)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def env(d, k, attack=0.002):
    return np.minimum(t(d) / attack, 1) * np.exp(-t(d) * k)


def drive(x, g):
    return np.tanh(x * g)


def save(name, x, peak=0.85):
    x = x / (np.abs(x).max() + 1e-9) * peak
    n = min(len(x), 200)
    if name != "engine":
        x[-n:] *= np.linspace(1, 0, n)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def effects():
    save("shot", drive(lp(noise(.12), 5000) * env(.12, 45) + sweep(.12, 420, 90) * env(.12, 35), 2.5))
    save("shotgun", drive(lp(noise(.4), 3000) * env(.4, 12) * 1.4 + sweep(.4, 200, 45) * env(.4, 10), 3))
    save("boom", drive(lp(noise(.7), 900) * env(.7, 6) * 2 + sweep(.7, 130, 32) * env(.7, 5), 3))
    save("bigboom", drive(lp(noise(2.4), 600) * env(2.4, 1.8) * 2.5 + sweep(2.4, 110, 24) * env(2.4, 1.6), 3.5))
    z = noise(.3) * (np.sin(2 * np.pi * 55 * t(.3)) > .2)
    save("zap", hp(z, 1200) * env(.3, 11) + np.sign(sweep(.3, 2400, 300)) * env(.3, 16) * .35)
    save("laser", drive(sweep(.32, 2100, 260, 5) + .5 * sweep(.32, 3150, 390, 5), 1.6) * env(.32, 10))
    save("harpoon", sweep(.45, 900, 110) * env(.45, 9) + hp(noise(.45), 2500) * env(.45, 22) * .7)
    save("rocket", lp(noise(.7), 1800) * np.minimum(t(.7) / .06, 1) * np.exp(-t(.7) * 4.5) + sweep(.7, 260, 520, 2) * env(.7, 7) * .3)
    save("pickup", (np.sin(2 * np.pi * 1180 * t(.14)) + .5 * np.sin(2 * np.pi * 1770 * t(.14))) * env(.14, 30))
    save("select", (np.sign(np.sin(2 * np.pi * 330 * t(.1))) * .5 + noise(.1) * .5) * env(.1, 38))
    save("hit", hp(noise(.07), 1800) * env(.07, 60) + np.sin(2 * np.pi * 740 * t(.07)) * env(.07, 55))
    clang = sum(np.sin(2 * np.pi * f * t(.5)) * env(.5, k) for f, k in [(312, 9), (521, 11), (847, 14), (1330, 19), (2110, 26)])
    save("clang", clang + lp(noise(.5), 3000) * env(.5, 40) * 2)
    save("flame", lp(hp(noise(.35), 200), 1400) * np.sin(np.pi * t(.35) / .35))
    save("saw", (np.sign(np.sin(2 * np.pi * 610 * t(.18))) + hp(noise(.18), 3000)) * env(.18, 18))
    save("hurt", drive(clang[: int(SR * .35)] * .5 + lp(noise(.35), 700) * env(.35, 12) * 2.5, 2.5))
    save("boost", lp(noise(1.4), 2600) * np.minimum(t(1.4) / .1, 1) * np.exp(-t(1.4) * 2.2) + drive(sweep(1.4, 70, 210, 2), 4) * env(1.4, 2.4, .05) * .7)
    h = sum(drive(np.sin(2 * np.pi * f * t(1.6)) + .4 * np.sin(4 * np.pi * f * t(1.6)), 3) for f in (103, 131, 155))
    save("horn", lp(h, 1500) * np.minimum(t(1.6) / .06, 1) * np.minimum((1.6 - t(1.6)) / .3, 1))
    save("warn", np.sign(np.sin(2 * np.pi * np.where(t(.36) % .18 < .09, 660, 495) * t(.36))) * .5 * env(.36, 4))
    for name, notes, d in (("levelup", (62, 65, 69, 74), .09), ("evolve", (50, 57, 62, 66, 69, 74, 78), .1), ("gameover", (57, 53, 50, 45, 38), .24)):
        total = np.zeros(int(SR * (d * len(notes) + 1.0)))
        for i, m in enumerate(notes):
            f = 440 * 2 ** ((m - 69) / 12)
            s = drive(np.sin(2 * np.pi * f * t(.9)) + .5 * np.sin(4 * np.pi * f * t(.9)), 2) * env(.9, 5)
            a = int(i * d * SR)
            total[a:a + len(s)] += s
        save(name, total)
    # engine: whole number of cycles so it loops cleanly
    d = 2.0
    e = sum(np.sin(2 * np.pi * 41 * k * t(d) + k * k) / k ** .8 for k in range(1, 14))
    e *= 1 + .35 * np.sin(2 * np.pi * 20.5 * t(d))
    save("engine", drive(lp(e, 420), .5), .7)


def music():
    """Original 16-bar loop at 138 bpm: fuzz bass, tribal drums, a slide-guitar-ish lead."""
    bpm = 138
    six = 60 / bpm / 4
    bars = 16
    n = int(SR * six * 16 * bars)
    mix = np.zeros(n + SR * 2)

    def put(x, step, g):
        a = int(step * six * SR)
        mix[a:a + len(x)] += x * g

    def note(m):
        return 440 * 2 ** ((m - 69) / 12)

    kick = drive(sweep(.32, 170, 42, 7) * env(.32, 9), 2)
    snare = lp(noise(.24), 5500) * env(.24, 17) + np.sin(2 * np.pi * 185 * t(.24)) * env(.24, 22)
    hat = hp(noise(.05), 6500) * env(.05, 75)
    toms = [sweep(.34, f * 1.6, f, 6) * env(.34, 9) for f in (82, 110, 147)]
    pipe = sum(np.sin(2 * np.pi * f * t(.3)) * env(.3, 16) for f in (623, 991, 1480))
    roots = [38, 38, 41, 36, 38, 38, 43, 41]
    riff = [0, None, 0, 0, None, 12, 0, None, 0, 3, None, 0, 10, None, 7, 5]
    lead = {8: [(0, 62, 6), (6, 65, 4), (10, 67, 6)], 9: [(0, 69, 10), (10, 67, 6)], 10: [(0, 65, 6), (6, 67, 4), (10, 65, 6)],
            11: [(0, 60, 14)], 12: [(0, 62, 4), (4, 69, 6), (10, 72, 6)], 13: [(0, 74, 10), (10, 72, 6)], 14: [(0, 70, 8), (8, 67, 8)], 15: [(0, 69, 14)]}
    for b in range(bars):
        s0 = b * 16
        root = roots[b % 8]
        for i in range(16):
            s = s0 + i
            if i in (0, 6, 8) or (i == 14 and b % 2):
                put(kick, s, 1.0)
            if i in (4, 12):
                put(snare, s, .6)
            if b >= 2:
                put(hat, s, .22 if i % 4 == 2 else .1)
            if b >= 4 and (i * 7 + b) % 5 == 0:
                put(toms[(i + b) % 3], s, .5)
            if b % 4 == 3 and i >= 10:
                put(toms[2 - (i - 10) // 2], s, .75)
            if i in (3, 11) and b >= 6:
                put(pipe, s, .1)
            if riff[i] is not None:
                d = six * 1.7
                f = note(root + riff[i])
                w = sum(np.sin(2 * np.pi * f * k * t(d)) / k for k in range(1, 9)) + .5 * np.sin(2 * np.pi * f * 1.006 * t(d))
                put(lp(drive(w * np.exp(-t(d) * 5), 3.2), 1500), s, .34)
        if b % 2 == 0:
            d = six * 32
            pad = sum(np.sin(2 * np.pi * note(root + 12 + q) * v * t(d)) for q in (0, 7, 15) for v in (.997, 1.003))
            put(pad * np.minimum(t(d) / .5, 1) * np.minimum((d - t(d)) / .4, 1), s0, .035)
        for at, m, ln in lead.get(b, []):
            d = six * ln * 1.1
            bend = note(m) * (1 - .055 * np.exp(-t(d) * 18)) * (1 + .006 * np.sin(2 * np.pi * 5.6 * t(d)) * np.minimum(t(d) * 4, 1))
            w = np.sin(2 * np.pi * np.cumsum(bend) / SR)
            put(lp(drive(w * 1.2 + .4 * np.roll(w, 40), 4), 2600) * np.minimum(t(d) / .02, 1) * np.exp(-t(d) * 1.5), s0 + at, .17)
    mix[:SR * 2] += mix[n:n + SR * 2]  # wrap tails so the loop is seamless
    save("music", drive(mix[:n], 1.1), .9)
    src = os.path.join(OUT, "music.wav")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-c:a", "libvorbis", "-q:a", "4", src[:-3] + "ogg"], check=True)
    os.remove(src)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    effects()
    music()
