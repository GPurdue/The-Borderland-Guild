#!/usr/bin/env python3
"""Synthesises every sound in the game from scratch and writes them to sounds/ as .ogg.

Needs numpy and ffmpeg (with libvorbis). Run from anywhere:
    python3 tools/make_sounds.py
Everything is seeded, so the output is the same each time.
"""
import os
import subprocess
import tempfile
import wave

import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sounds")
rng = np.random.default_rng(7)


# ---------------------------------------------------------------- building blocks

def t_axis(dur):
    return np.arange(int(dur * SR)) / SR


def decay(dur, tau, attack=0.002):
    t = t_axis(dur)
    return np.minimum(t / attack, 1.0) * np.exp(-t / tau)


def noise(dur):
    return rng.standard_normal(int(dur * SR))


def band(x, lo, hi):
    """Band-pass by FFT. The filter is circular, so a looped buffer stays seamless."""
    f = np.fft.rfft(x)
    freqs = np.fft.rfftfreq(len(x), 1.0 / SR)
    mask = np.clip((freqs - lo * 0.7) / (lo * 0.3 + 1e-9), 0, 1) * np.clip((hi * 1.3 - freqs) / (hi * 0.3), 0, 1)
    return np.fft.irfft(f * mask, len(x))


def tone(freq, dur, tau, partials=((1, 1.0),), attack=0.002):
    t = t_axis(dur)
    out = np.zeros_like(t)
    for mult, amp in partials:
        out += amp * np.sin(2 * np.pi * freq * mult * t) * np.exp(-t / (tau / (1 + 0.6 * (mult - 1))))
    return out * np.minimum(t / attack, 1.0)


def pluck(freq, dur, tau=0.6, bright=1.0):
    """A plucked string: harmonics that die away faster the higher they are."""
    parts = [(n, bright ** (n - 1) / n ** 1.3) for n in range(1, 9) if freq * n < SR / 2.2]
    return tone(freq, dur, tau, parts, attack=0.003)


def pad(x, dur):
    n = int(dur * SR)
    return np.pad(x, (0, max(0, n - len(x))))[:n]


def mix_at(buf, x, at, wrap=False):
    i = int(at * SR)
    if wrap:   # loops: whatever runs past the end comes back in at the start
        idx = (np.arange(len(x)) + i) % len(buf)
        np.add.at(buf, idx, x)
    else:
        end = min(len(buf), i + len(x))
        buf[i:end] += x[:end - i]


def norm(x, peak=0.8):
    m = np.max(np.abs(x))
    return x * (peak / m) if m > 0 else x


def fade_tail(x, ms=8):
    n = int(ms / 1000 * SR)
    x = x.copy()
    x[-n:] *= np.linspace(1, 0, n)
    return x


def save(name, x, quality=4):
    os.makedirs(OUT, exist_ok=True)
    pcm = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        path = tmp.name
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    dst = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", path, "-c:a", "libvorbis",
                    "-q:a", str(quality), "-map_metadata", "-1", "-fflags", "+bitexact",
                    "-flags:a", "+bitexact", dst], check=True)
    os.remove(path)
    print("%-8s %5.2fs %6d bytes" % (name, len(x) / SR, os.path.getsize(dst)))


# ---------------------------------------------------------------- effects

def sfx_click():   # a light wooden tick for buttons
    x = tone(1250, 0.06, 0.012, ((1, 1.0), (2.7, 0.4))) + 0.15 * band(noise(0.06), 2000, 6000) * decay(0.06, 0.005)
    return norm(fade_tail(x), 0.5)


def sfx_place():   # setting down a building plot: a soft thud and a knock
    d = 0.3
    x = tone(95, d, 0.09, ((1, 1.0), (2, 0.3))) + 0.6 * band(noise(d), 80, 700) * decay(d, 0.05)
    x += 0.35 * pad(tone(620, 0.08, 0.02, ((1, 1.0), (2.4, 0.5))), d)
    return norm(fade_tail(x), 0.75)


def sfx_flag():   # a pennant snapping in the air
    d = 0.25
    x = np.zeros(int(d * SR))
    for at, amp in ((0.0, 1.0), (0.09, 0.6)):
        mix_at(x, amp * band(noise(0.08), 700, 3000) * decay(0.08, 0.02), at)
    mix_at(x, 0.5 * tone(240, 0.1, 0.03), 0.0)
    return norm(fade_tail(x), 0.6)


def sfx_road():   # a spade scraping dirt
    d = 0.35
    t = t_axis(d)
    env = np.sin(np.pi * np.clip(t / 0.3, 0, 1)) ** 2
    x = band(noise(d), 300, 2200) * env * (0.7 + 0.3 * np.sin(2 * np.pi * 23 * t))
    return norm(fade_tail(x), 0.55)


def sfx_remove():   # timber and stones tumbling down
    d = 0.7
    x = np.zeros(int(d * SR))
    for i in range(9):
        at = 0.02 + i * 0.06 + rng.uniform(0, 0.03)
        amp = 1.0 - i * 0.09
        mix_at(x, amp * band(noise(0.12), 120, 1500) * decay(0.12, 0.03), at)
        mix_at(x, amp * 0.5 * tone(rng.uniform(90, 200), 0.15, 0.04), at)
    return norm(fade_tail(x), 0.7)


def sfx_hammer():   # one blow of a builder's hammer on timber
    d = 0.18
    x = tone(560, d, 0.035, ((1, 1.0), (2.76, 0.45), (5.4, 0.2))) + 0.5 * band(noise(d), 1500, 6000) * decay(d, 0.006)
    x += 0.5 * tone(140, d, 0.03)
    return norm(fade_tail(x), 0.55)


def sfx_built():   # a little rising chime when a building is finished
    d = 1.3
    x = np.zeros(int(d * SR))
    for i, f in enumerate((587.3, 740.0, 880.0, 1174.7)):
        mix_at(x, pluck(f, 0.9, 0.35, 0.55) * (0.8 if i < 3 else 1.0), i * 0.1)
    return norm(fade_tail(x), 0.6)


def sfx_chop():   # an axe biting into a trunk
    d = 0.3
    x = 0.8 * band(noise(d), 900, 4000) * decay(d, 0.012)
    x += tone(170, d, 0.06, ((1, 1.0), (2.3, 0.4))) + 0.5 * band(noise(d), 100, 600) * decay(d, 0.04)
    return norm(fade_tail(x), 0.6)


def sfx_fall():   # a creak, a swish through the air and a thump
    d = 1.4
    t = t_axis(0.5)
    f = 180 + 60 * np.sin(2 * np.pi * 3 * t) - 80 * t
    creak = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * (1 + 0.5 * np.sin(2 * np.pi * 31 * t))
    creak = band(creak, 300, 1800) * np.sin(np.pi * t / 0.5) * 0.5
    x = np.zeros(int(d * SR))
    mix_at(x, creak, 0.0)
    ts = t_axis(0.4)
    mix_at(x, 0.4 * band(noise(0.4), 500, 2500) * np.sin(np.pi * ts / 0.4) ** 2, 0.45)
    mix_at(x, tone(60, 0.5, 0.15) + 0.9 * band(noise(0.5), 50, 500) * decay(0.5, 0.12), 0.82)
    return norm(fade_tail(x), 0.8)


def sfx_saw():   # two strokes of a two-man saw
    d = 1.0
    t = t_axis(d)
    stroke = np.abs(np.sin(np.pi * t / 0.5)) ** 0.7
    teeth = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * (70 + 20 * np.cos(2 * np.pi * t / 0.5)) * t))
    x = band(noise(d), 1500, 6500) * stroke * teeth
    return norm(fade_tail(x), 0.4)


def sfx_stone():   # a pick ringing on rock
    d = 0.35
    x = tone(2350, d, 0.05, ((1, 1.0), (1.58, 0.6), (2.23, 0.35)))
    x += 0.8 * band(noise(d), 800, 5000) * decay(d, 0.01) + 0.4 * band(noise(d), 100, 800) * decay(d, 0.05)
    return norm(fade_tail(x), 0.45)


def sfx_splash():   # a line landing in the pond
    d = 0.6
    x = 0.8 * band(noise(d), 500, 5000) * decay(d, 0.07, 0.008)
    for i in range(4):
        mix_at(x, 0.25 * tone(rng.uniform(700, 1300), 0.08, 0.02), 0.1 + i * 0.08 + rng.uniform(0, 0.04))
    return norm(fade_tail(x), 0.45)


def sfx_dig():   # a spade going into soft earth
    d = 0.25
    x = 0.8 * band(noise(d), 200, 1800) * decay(d, 0.05, 0.01) + 0.4 * tone(120, d, 0.05)
    return norm(fade_tail(x), 0.45)


def sfx_mine():   # a pick striking deep in a mine, with a rumble of falling rock
    d = 0.5
    x = 0.7 * tone(1650, d, 0.04, ((1, 1.0), (1.47, 0.5), (2.1, 0.3)))
    x += 0.7 * band(noise(d), 600, 3500) * decay(d, 0.012)
    x += 0.6 * band(noise(d), 60, 400) * decay(d, 0.18, 0.02)
    return norm(fade_tail(x), 0.5)


def sfx_furnace():   # bellows pumping the furnace: a breathy roar and crackling sparks
    d = 1.4
    t = t_axis(d)
    env = np.sin(np.pi * np.clip(t / 1.2, 0, 1)) ** 1.5
    x = band(noise(d), 80, 700) * env + 0.35 * band(noise(d), 700, 2500) * env ** 2
    for i in range(7):
        mix_at(x, 0.5 * band(noise(0.02), 2000, 7000) * decay(0.02, 0.004), rng.uniform(0.1, 1.2))
    return norm(fade_tail(x), 0.45)


def sfx_anvil():   # a hammer ringing on an anvil
    d = 0.9
    x = tone(1180, d, 0.25, ((1, 1.0), (2.76, 0.5), (4.1, 0.35), (5.9, 0.2)))
    x += 0.6 * band(noise(d), 2000, 8000) * decay(d, 0.004)
    return norm(fade_tail(x), 0.4)


# ---------------------------------------------------------------- loops

def loop_birds(dur=24.0):
    buf = np.zeros(int(dur * SR))
    at = 0.4
    while at < dur:
        kind = rng.integers(3)
        base = rng.uniform(2600, 4200)
        if kind == 0:   # a few falling whistles
            for i in range(rng.integers(2, 5)):
                n = rng.uniform(0.07, 0.12)
                t = t_axis(n)
                f = base * (1.15 - 0.35 * t / n) + 120 * np.sin(2 * np.pi * 38 * t)
                mix_at(buf, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / n) ** 2, at + i * 0.15, True)
        elif kind == 1:   # a quick trill
            n = rng.uniform(0.3, 0.55)
            t = t_axis(n)
            f = base + 500 * np.sin(2 * np.pi * 22 * t)
            mix_at(buf, 0.7 * np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / n), at, True)
        else:   # two notes, up then down
            for i, m in enumerate((1.0, 1.25, 0.9)):
                n = 0.1
                t = t_axis(n)
                mix_at(buf, np.sin(2 * np.pi * base * m * t) * np.sin(np.pi * t / n) ** 2, at + i * 0.13, True)
        at += rng.uniform(1.3, 3.6)
    return norm(buf, 0.5)


def loop_wind(dur=12.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = band(rng.standard_normal(n), 150, 900)
    whistle = band(rng.standard_normal(n), 520, 640) * 0.6
    # Slow swells with a whole number of cycles in the loop, so it joins up.
    swell = 0.6 + 0.25 * np.sin(2 * np.pi * 2 * t / dur) + 0.15 * np.sin(2 * np.pi * 5 * t / dur + 1.0)
    return norm((x + whistle * swell) * swell, 0.6)


# ---------------------------------------------------------------- music

NOTE = {"D3": 146.8, "E3": 164.8, "F#3": 185.0, "G3": 196.0, "A3": 220.0, "B3": 246.9,
        "D2": 73.4, "G2": 98.0, "A2": 110.0, "B2": 123.5,
        "D4": 293.7, "E4": 329.6, "F#4": 370.0, "G4": 392.0, "A4": 440.0, "B4": 493.9,
        "D5": 587.3, "E5": 659.3, "F#5": 740.0, "A5": 880.0}

# A gentle tune in D: four chords played twice, the melody changing the second time round.
CHORDS = [("D2", ["D3", "F#3", "A3"]), ("B2", ["B2", "D3", "F#3"]),
          ("G2", ["G3", "B3", "D3"]), ("A2", ["A3", "E3", "A2"])]
MELODY = [
    # (beat, note, beats long)
    (0, "F#4", 1), (1, "A4", 1), (2, "B4", 1.5), (3.5, "A4", 0.5),
    (4, "F#4", 1), (5, "D4", 1), (6, "E4", 2),
    (8, "D4", 1), (9, "E4", 1), (10, "F#4", 1), (11, "A4", 1),
    (12, "E4", 1.5), (13.5, "F#4", 0.5), (14, "E4", 2),
    (16, "A4", 1), (17, "B4", 1), (18, "D5", 1.5), (19.5, "B4", 0.5),
    (20, "A4", 1), (21, "F#4", 1), (22, "B4", 2),
    (24, "A4", 1), (25, "F#4", 0.5), (25.5, "E4", 0.5), (26, "D4", 1), (27, "E4", 1),
    (28, "F#4", 1), (29, "E4", 1), (30, "D4", 2),
]


def music(bpm=80):
    beat = 60.0 / bpm
    dur = 32 * beat
    buf = np.zeros(int(dur * SR))
    for bar in range(8):
        root, chord = CHORDS[bar % 4]
        t0 = bar * 4 * beat
        mix_at(buf, 0.55 * pluck(NOTE[root], 2.5, 0.9, 0.4), t0, True)
        mix_at(buf, 0.35 * pluck(NOTE[root] * 1.5, 1.8, 0.6, 0.4), t0 + 2 * beat, True)
        for i, b in enumerate((0.5, 1.5, 2.5, 3.5)):   # a soft broken chord on the off-beats
            mix_at(buf, 0.16 * pluck(NOTE[chord[i % 3]] * 2, 1.0, 0.35, 0.5), t0 + b * beat, True)
        # a quiet held pad under each bar
        t = t_axis(4 * beat)
        env = np.sin(np.pi * t / (4 * beat)) ** 1.5
        p = sum(np.sin(2 * np.pi * NOTE[c] * t) + 0.3 * np.sin(4 * np.pi * NOTE[c] * t) for c in chord)
        mix_at(buf, 0.05 * p * env, t0, True)
    for b, n, length in MELODY:
        mix_at(buf, 0.5 * pluck(NOTE[n], max(1.2, length * beat + 0.8), 0.25 + 0.2 * length, 0.6), b * beat, True)
    return norm(buf, 0.7)


def main():
    for name, fn in [("click", sfx_click), ("place", sfx_place), ("flag", sfx_flag), ("road", sfx_road),
                     ("remove", sfx_remove), ("hammer", sfx_hammer), ("built", sfx_built),
                     ("chop", sfx_chop), ("fall", sfx_fall), ("saw", sfx_saw), ("stone", sfx_stone),
                     ("splash", sfx_splash), ("dig", sfx_dig), ("mine", sfx_mine),
                     ("furnace", sfx_furnace), ("anvil", sfx_anvil)]:
        save(name, fn(), 3)
    save("birds", loop_birds(), 2)
    save("wind", loop_wind(), 1)
    save("music", music(), 3)


if __name__ == "__main__":
    main()
