#!/usr/bin/env python3
"""Generate Phase 3B support sounds: mortar thump, incoming whistle, smoke pop,
drone buzz and jet pass. Run from the project root with python3."""
import math
import os
import random
import struct
import wave

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sounds")
RATE = 22050


def write_wav(name, samples, peak=0.86):
    mx = max(1e-6, max(abs(v) for v in samples))
    scale = peak / mx
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, v * scale)) * 32767)) for v in samples))
    print("wrote", path)


def lowpass(samples, alpha):
    out = []
    y = 0.0
    for v in samples:
        y += alpha * (v - y)
        out.append(y)
    return out


def make_mortar_fire(rng):
    n = int(RATE * 0.62)
    out = []
    for i in range(n):
        t = i / RATE
        env = min(1.0, t / 0.004) * math.exp(-t * 11.0)
        thump = math.sin(2 * math.pi * (74.0 - 40.0 * t) * t) * 0.9
        tube = math.sin(2 * math.pi * 148.0 * t) * 0.45 * math.exp(-t * 24.0)
        air = rng.uniform(-1, 1) * math.exp(-t * 18.0) * 0.6
        out.append((thump + tube + air) * env)
    return lowpass(out, 0.22)


def make_incoming(rng):
    n = int(RATE * 1.25)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / RATE
        u = t / 1.25
        freq = 1650.0 - 950.0 * u
        phase += 2 * math.pi * freq / RATE
        env = (0.15 + 0.85 * u * u) * min(1.0, (1.25 - t) / 0.05)
        tone = math.sin(phase) * 0.55 + math.sin(phase * 0.5) * 0.18
        wind = rng.uniform(-1, 1) * 0.25 * u
        out.append((tone + wind) * env)
    return out


def make_smoke_pop(rng):
    n = int(RATE * 0.85)
    out = []
    for i in range(n):
        t = i / RATE
        pop = math.exp(-t * 55.0) * (rng.uniform(-1, 1) * 0.9 + math.sin(2 * math.pi * 110.0 * t) * 0.7)
        hiss = rng.uniform(-1, 1) * 0.38 * min(1.0, t / 0.03) * math.exp(-t * 3.8)
        out.append(pop + hiss)
    return lowpass(out, 0.5)


def make_drone_buzz(rng):
    n = int(RATE * 0.8)
    out = []
    for i in range(n):
        t = i / RATE
        env = min(1.0, t / 0.06) * min(1.0, (0.8 - t) / 0.08)
        chop = 0.72 + 0.28 * math.sin(2 * math.pi * 27.0 * t)
        hum = math.sin(2 * math.pi * 186.0 * t) * 0.5 + math.sin(2 * math.pi * 372.0 * t) * 0.22 + math.sin(2 * math.pi * 744.0 * t) * 0.08
        out.append((hum * chop + rng.uniform(-1, 1) * 0.08) * env)
    return out


def make_jet_pass(rng):
    n = int(RATE * 1.7)
    out = []
    for i in range(n):
        t = i / RATE
        u = t / 1.7
        env = math.sin(math.pi * u) ** 1.4
        sweep = 1.0 - 0.55 * abs(u - 0.5) * 2.0
        rush = rng.uniform(-1, 1) * (0.35 + 0.65 * env)
        whine = math.sin(2 * math.pi * 520.0 * sweep * t) * 0.22
        roar = math.sin(2 * math.pi * 68.0 * t) * 0.5
        out.append((rush + whine + roar) * env)
    return lowpass(out, 0.32)


def main():
    jobs = {
        "mortar_fire": make_mortar_fire,
        "incoming_whistle": make_incoming,
        "smoke_pop": make_smoke_pop,
        "drone_buzz": make_drone_buzz,
        "jet_pass": make_jet_pass,
    }
    for i, (name, fn) in enumerate(jobs.items()):
        write_wav(name, fn(random.Random(4100 + i)))


if __name__ == "__main__":
    main()
