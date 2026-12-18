#!/usr/bin/env python3
"""Original synthesized sound effects for Counterfire (no samples, pure math).
Run from the project root: python3 tools/gen_sounds.py
"""
import math
import os
import random
import struct
import wave

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sounds")


def write_wav(name, samples, peak=0.86):
    os.makedirs(OUT, exist_ok=True)
    hi = max(1e-9, max(abs(s) for s in samples))
    scale = peak / hi
    data = bytearray()
    for s in samples:
        v = int(max(-1.0, min(1.0, s * scale)) * 32000)
        data += struct.pack("<h", v)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(bytes(data))
    print("wrote", os.path.relpath(path), len(samples) / SR, "s")


def one_pole_lp(samples, cutoff):
    a = math.exp(-2.0 * math.pi * cutoff / SR)
    out = []
    y = 0.0
    for x in samples:
        y = (1.0 - a) * x + a * y
        out.append(y)
    return out


def highpass(samples, cutoff):
    lp = one_pole_lp(samples, cutoff)
    return [x - l for x, l in zip(samples, lp)]


def noise(dur, rng):
    return [rng.uniform(-1.0, 1.0) for _ in range(int(dur * SR))]


def env(i, n, attack=0.002, decay=4.0, power=1.0):
    t = i / SR
    a = min(1.0, t / max(attack, 1e-5))
    d = math.exp(-decay * t)
    return a * (d ** power)


def gunshot(dur, rng, crack=0.7, boom_hz=120.0, boom_decay=28.0, body_decay=46.0, lowpass=4200.0, thump_mix=0.6):
    n = int(dur * SR)
    burst = [rng.uniform(-1.0, 1.0) * env(i, n, 0.0006, body_decay * 1.15) for i in range(n)]
    bright = highpass(burst, 900.0)
    body = one_pole_lp(burst, lowpass)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        phase += 2.0 * math.pi * boom_hz * (1.0 + 1.3 * math.exp(-t * 60.0)) / SR
        thump = math.sin(phase) * math.exp(-boom_decay * t) * thump_mix
        click = (1.0 if i < 34 else 0.0) * crack * rng.uniform(-1.0, 1.0) * (1.0 - i / 34.0)
        out.append(bright[i] * 0.65 + body[i] * 0.95 + thump + click)
    return out


def make_rifle(rng):
    return gunshot(0.20, rng, crack=0.55, boom_hz=150.0, boom_decay=34.0, body_decay=52.0, lowpass=5200.0, thump_mix=0.42)


def make_saw(rng):
    s = gunshot(0.16, rng, crack=0.5, boom_hz=125.0, boom_decay=42.0, body_decay=66.0, lowpass=4300.0, thump_mix=0.7)
    # short mechanical rattle tail
    for i in range(int(0.06 * SR) + 1, len(s)):
        s[i] += 0.08 * math.sin(2.0 * math.pi * 230.0 * i / SR) * math.exp(-(i / SR - 0.06) * 55.0)
    return s


def make_ak(rng):
    s = gunshot(0.23, rng, crack=0.45, boom_hz=98.0, boom_decay=24.0, body_decay=38.0, lowpass=3000.0, thump_mix=0.8)
    for i in range(len(s)):
        t = i / SR
        s[i] += 0.10 * math.sin(2.0 * math.pi * 190.0 * t + 2.0 * math.sin(2.0 * math.pi * 37.0 * t)) * math.exp(-t * 22.0)
    return s


def make_cannon(rng):
    n = int(1.15 * SR)
    raw = noise(1.15, rng)
    raw = [raw[i] * env(i, n, 0.0008, 3.4, 1.45) for i in range(n)]
    low = one_pole_lp(raw, 520.0)
    brushed = highpass(raw, 700.0)
    out = []
    phase = 0.0
    phase2 = 0.0
    for i in range(n):
        t = i / SR
        f = 46.0 + 75.0 * math.exp(-t * 18.0)
        phase += 2.0 * math.pi * f / SR
        phase2 += 2.0 * math.pi * f * 1.52 / SR
        thump = math.sin(phase) * math.exp(-t * 5.6) * 0.95 + math.sin(phase2) * math.exp(-t * 9.0) * 0.35
        crack = highpass(noise(0.05, rng), 1400.0)
        c = 0.0
        if i < len(crack):
            c = crack[i] * (1.0 - i / len(crack)) * 0.9
        out.append(thump + low[i] * 2.1 + brushed[i] * 0.38 + c)
    return out


def make_explosion(rng):
    n = int(1.45 * SR)
    raw = noise(1.45, rng)
    raw = [raw[i] * env(i, n, 0.001, 2.6, 1.35) for i in range(n)]
    rumble = one_pole_lp(raw, 260.0)
    hiss = highpass(raw, 1100.0)
    out = []
    p1 = 0.0
    p2 = 0.0
    for i in range(n):
        t = i / SR
        f = 34.0 + 95.0 * math.exp(-t * 12.0)
        p1 += 2.0 * math.pi * f / SR
        p2 += 2.0 * math.pi * (f * 1.48) / SR
        boom = math.sin(p1) * math.exp(-t * 3.8) + 0.4 * math.sin(p2) * math.exp(-t * 6.2)
        crack = 0.0
        if i < int(0.03 * SR):
            crack = rng.uniform(-1, 1) * (1.0 - i / (0.03 * SR))
        crackle = 0.0
        if 0.08 < t < 1.1 and rng.random() < 0.0022:
            crackle = rng.uniform(-0.6, 0.6)
        out.append(boom * 0.9 + rumble[i] * 2.7 + hiss[i] * 0.55 + crack * 0.8 + crackle * math.exp(-t * 1.2))
    return out


def make_collapse(rng):
    n = int(1.35 * SR)
    raw = noise(1.35, rng)
    raw = [raw[i] * env(i, n, 0.01, 2.2, 1.2) for i in range(n)]
    rumble = one_pole_lp(raw, 180.0)
    grit = highpass(raw, 900.0)
    out = [rumble[i] * 3.0 + grit[i] * 0.5 for i in range(n)]
    # Debris knocks.
    for start_s, hz, amp in [(0.04, 95.0, 0.9), (0.19, 140.0, 0.6), (0.36, 70.0, 0.8), (0.55, 180.0, 0.45), (0.72, 110.0, 0.55), (0.93, 85.0, 0.4)]:
        s0 = int(start_s * SR)
        for i in range(s0, min(n, s0 + int(0.16 * SR))):
            t = (i - s0) / SR
            out[i] += amp * math.sin(2.0 * math.pi * hz * t * (1.0 - t * 1.5)) * math.exp(-t * 34.0)
            if i - s0 < 70:
                out[i] += amp * 0.6 * rng.uniform(-1, 1) * (1.0 - (i - s0) / 70.0)
    return out


def make_ui(rng):
    n = int(0.065 * SR)
    out = []
    for i in range(n):
        t = i / SR
        e = math.exp(-t * 70.0)
        out.append((math.sin(2.0 * math.pi * 760.0 * t) * 0.7 + math.sin(2.0 * math.pi * 1520.0 * t) * 0.22) * e)
    return out


def make_hit(rng):
    n = int(0.26 * SR)
    out = []
    for i in range(n):
        t = i / SR
        ping = math.sin(2.0 * math.pi * 640.0 * t) * math.exp(-t * 22.0) * 0.6
        ping += math.sin(2.0 * math.pi * 935.0 * t + 0.4) * math.exp(-t * 28.0) * 0.45
        ping += math.sin(2.0 * math.pi * 1480.0 * t) * math.exp(-t * 40.0) * 0.3
        knock = math.sin(2.0 * math.pi * 110.0 * t) * math.exp(-t * 34.0) * 0.8
        nz = rng.uniform(-1, 1) * math.exp(-t * 44.0) * 0.55
        out.append(ping + knock + nz)
    return out


def make_alert(rng):
    n = int(0.48 * SR)
    out = []
    for i in range(n):
        t = i / SR
        f = 620.0 if t < 0.15 else 880.0
        if t > 0.30:
            f = 700.0
        e = min(1.0, t / 0.012) * (1.0 if t < 0.38 else max(0.0, 1.0 - (t - 0.38) / 0.1))
        w = math.sin(2.0 * math.pi * f * t) + 0.3 * math.sin(2.0 * math.pi * f * 2.0 * t)
        gate = 0.55 + 0.45 * math.sin(2.0 * math.pi * 28.0 * t)
        out.append(w * gate * e * 0.6)
    return out


def make_tank(rng):
    base = make_explosion(rng)
    n = int(2.0 * SR)
    out = [0.0] * n
    for i in range(min(n, len(base))):
        out[i] += base[i] * 1.1
    for i in range(n):
        t = i / SR
        if 0.15 < t < 1.6:
            f = 150.0 - 60.0 * t + 9.0 * math.sin(2.0 * math.pi * 6.5 * t)
            out[i] += 0.4 * math.sin(2.0 * math.pi * f * t) * math.exp(-(t - 0.15) * 2.4) * min(1.0, (t - 0.15) / 0.1)
    return out


def make_rpg(rng):
    n = int(0.95 * SR)
    raw = noise(0.95, rng)
    out = []
    tri = 0.0
    for i in range(n):
        t = i / SR
        # ignition pop
        pop = math.exp(-t * 46.0) * math.sin(2.0 * math.pi * 135.0 * t) * 1.0
        if i < 60:
            pop += rng.uniform(-1, 1) * (1.0 - i / 60.0) * 0.8
        # whoosh: rising then falling airy band
        whoosh_env = min(1.0, t / 0.035) * math.exp(-t * 3.6)
        cutoff = 1600.0 + 1600.0 * math.sin(min(1.0, t / 0.8) * math.pi)
        alpha = 1.0 - math.exp(-2.0 * math.pi * cutoff / SR)
        tri += alpha * (raw[i] - tri)
        whoosh = (raw[i] - tri) * whoosh_env * 1.35 + tri * whoosh_env * 0.4
        tail = raw[i] * math.exp(-t * 4.0) * 0.22
        out.append(pop + whoosh + tail)
    return out


def make_shot_rifle(rng):
    s = gunshot(0.22, rng, crack=0.62, boom_hz=142.0, boom_decay=32.0, body_decay=48.0, lowpass=4300.0, thump_mix=0.55)
    n = len(s)
    for i in range(n):
        t = i / SR
        s[i] += 0.05 * rng.uniform(-1, 1) * math.exp(-t * 16.0)
    return s


def make_shot_smg(rng):
    return gunshot(0.14, rng, crack=0.72, boom_hz=185.0, boom_decay=48.0, body_decay=70.0, lowpass=5200.0, thump_mix=0.34)


def make_shot_lmg(rng):
    s = gunshot(0.19, rng, crack=0.52, boom_hz=112.0, boom_decay=38.0, body_decay=58.0, lowpass=3800.0, thump_mix=0.86)
    for i in range(int(0.05 * SR), len(s)):
        t = i / SR
        s[i] += 0.07 * math.sin(2.0 * math.pi * 212.0 * i / SR) * math.exp(-(t - 0.05) * 52.0)
    return s


def make_shot_dmr(rng):
    n = int(0.36 * SR)
    base = gunshot(0.36, rng, crack=0.88, boom_hz=118.0, boom_decay=22.0, body_decay=30.0, lowpass=3600.0, thump_mix=0.72)
    out = list(base)
    # Hill echo tail.
    for i in range(int(0.09 * SR), n):
        t = i / SR
        out[i] += 0.10 * rng.uniform(-1, 1) * math.exp(-(t - 0.09) * 9.0) * (0.6 + 0.4 * math.sin(t * 42.0))
    return out


def make_ricochet(rng, start_hz=2700.0, end_hz=1250.0, dur=0.42):
    n = int(dur * SR)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        k = t / dur
        f = start_hz * (1.0 - k) ** 1.4 + end_hz * k
        f *= 1.0 + 0.035 * math.sin(2.0 * math.pi * 48.0 * t)
        phase += 2.0 * math.pi * f / SR
        whine = math.sin(phase) * math.exp(-t * 7.0)
        whine += 0.35 * math.sin(phase * 2.01) * math.exp(-t * 11.0)
        spang = (rng.uniform(-1, 1) if t < 0.012 else 0.0) * (1.0 - t / 0.012)
        grit = rng.uniform(-1, 1) * math.exp(-t * 26.0) * 0.35
        out.append(whine * 0.55 + spang * 0.7 + grit)
    return out


def make_ricochet2(rng):
    return make_ricochet(rng, start_hz=1900.0, end_hz=820.0, dur=0.50)


def make_reload(rng):
    n = int(1.05 * SR)
    out = [0.0] * n

    def click(at, amp, hz):
        s0 = int(at * SR)
        for i in range(s0, min(n, s0 + int(0.06 * SR))):
            t = (i - s0) / SR
            out[i] += amp * (math.sin(2.0 * math.pi * hz * t) * math.exp(-t * 70.0) + 0.5 * rng.uniform(-1, 1) * math.exp(-t * 110.0))

    def slide(t0, t1, amp):
        s0, s1 = int(t0 * SR), int(t1 * SR)
        prev = 0.0
        for i in range(s0, min(n, s1)):
            k = (i - s0) / max(1, s1 - s0)
            raw = rng.uniform(-1, 1)
            prev = prev * 0.72 + raw * 0.28
            envl = math.sin(k * math.pi) ** 0.7 * (0.75 + 0.25 * math.sin(k * 90.0))
            out[i] += amp * prev * envl

    click(0.02, 0.55, 900.0)
    slide(0.16, 0.44, 0.45)
    click(0.50, 0.75, 620.0)
    click(0.58, 0.5, 1100.0)
    slide(0.68, 0.88, 0.5)
    click(0.93, 0.7, 780.0)
    return out


def make_wounded(rng, base_hz=168.0, dur=0.62):
    n = int(dur * SR)
    out = []
    phase = 0.0
    phase2 = 0.0
    for i in range(n):
        t = i / SR
        k = t / dur
        f = base_hz * (1.0 - 0.38 * k) * (1.0 + 0.03 * math.sin(2.0 * math.pi * 6.2 * t))
        phase += 2.0 * math.pi * f / SR
        phase2 += 2.0 * math.pi * f * 2.42 / SR
        e = min(1.0, t / 0.07) * (1.0 - k) ** 1.3
        voice = math.sin(phase) + 0.45 * math.sin(phase2) + 0.2 * math.sin(phase * 3.1)
        breath = rng.uniform(-1, 1) * (0.25 + 0.2 * math.sin(2.0 * math.pi * 14.0 * t))
        out.append((voice * 0.55 + breath * 0.5) * e)
    return out


def make_wounded2(rng):
    return make_wounded(rng, base_hz=205.0, dur=0.52)


def make_radio(rng):
    n = int(0.42 * SR)
    out = []
    for i in range(n):
        t = i / SR
        static = rng.uniform(-1, 1) * (math.exp(-t * 22.0) * 0.6 + (0.28 if t < 0.36 else 0.0))
        beep = 0.0
        if 0.04 < t < 0.16:
            beep = math.sin(2.0 * math.pi * 1320.0 * t) * 0.55 + 0.2 * math.sin(2.0 * math.pi * 2640.0 * t)
        gate = 1.0 if (t < 0.17 or t > 0.36) else 0.45
        out.append((static * 0.32 * gate) + beep)
    return out


def make_radio_ack(rng):
    n = int(0.36 * SR)
    out = []
    for i in range(n):
        t = i / SR
        v = 0.0
        for (start, dur, hz) in [(0.02, 0.085, 1480.0), (0.16, 0.11, 1860.0)]:
            if start < t < start + dur:
                lt = t - start
                e = min(1.0, lt / 0.008) * min(1.0, (dur - lt) / 0.02)
                v += (math.sin(2.0 * math.pi * hz * t) * 0.7 + 0.2 * math.sin(2.0 * math.pi * hz * 2.0 * t)) * e
        v += rng.uniform(-1, 1) * 0.10 * (1.0 if t < 0.14 or (0.28 < t < 0.34) else 0.0)
        out.append(v)
    return out


def make_aid(rng):
    n = int(0.68 * SR)
    out = [0.0] * n
    prev = 0.0
    for i in range(n):
        t = i / SR
        raw = rng.uniform(-1, 1)
        prev = prev * 0.80 + raw * 0.20
        # cloth rustle
        envl = math.exp(-((t - 0.22) / 0.16) ** 2)
        cloth = prev * envl * 0.9
        # zip / tape pull
        zipf = 0.0
        if 0.10 < t < 0.34:
            k = (t - 0.10) / 0.24
            zipf = math.sin(2.0 * math.pi * (520.0 + 780.0 * k) * t) * math.sin(k * math.pi) * 0.22
        # soft two-tone confirmation
        tone = 0.0
        if 0.48 < t < 0.62:
            tone = math.sin(2.0 * math.pi * 660.0 * t) * 0.25 * min(1.0, (0.62 - t) / 0.05)
        out[i] = cloth + zipf + tone
    return out


def make_ammo(rng):
    n = int(0.38 * SR)
    out = []
    for i in range(n):
        t = i / SR
        v = 0.0
        for (at, amp, hz) in [(0.01, 0.8, 1750.0), (0.07, 0.55, 2250.0), (0.14, 0.65, 1420.0), (0.21, 0.45, 2680.0), (0.27, 0.5, 1880.0)]:
            if t >= at:
                lt = t - at
                v += amp * math.sin(2.0 * math.pi * hz * lt) * math.exp(-lt * 62.0)
                if lt < 0.01:
                    v += amp * 0.7 * rng.uniform(-1, 1) * (1.0 - lt / 0.01)
        out.append(v)
    return out


def make_ui_confirm(rng):
    n = int(0.12 * SR)
    out = []
    for i in range(n):
        t = i / SR
        f = 1180.0 if t < 0.05 else 1620.0
        e = min(1.0, t / 0.004) * math.exp(-t * 34.0)
        out.append((math.sin(2.0 * math.pi * f * t) * 0.7 + math.sin(2.0 * math.pi * f * 2.0 * t) * 0.2) * e)
    return out


def main():
    rng = random.Random(0xC0FFEE)
    makers = {
        "rifle": make_rifle, "saw": make_saw, "ak": make_ak, "rpg": make_rpg,
        "cannon": make_cannon, "explosion": make_explosion, "collapse": make_collapse,
        "ui": make_ui, "hit": make_hit, "alert": make_alert, "tank": make_tank,
        "shot_rifle": make_shot_rifle, "shot_smg": make_shot_smg, "shot_lmg": make_shot_lmg,
        "shot_dmr": make_shot_dmr, "ricochet": make_ricochet, "ricochet2": make_ricochet2,
        "reload": make_reload, "wounded": make_wounded, "wounded2": make_wounded2,
        "radio": make_radio, "radio_ack": make_radio_ack, "aid": make_aid, "ammo": make_ammo,
        "ui_confirm": make_ui_confirm,
    }
    for name, fn in makers.items():
        write_wav(name, fn(random.Random(rng.randrange(1 << 30))))


if __name__ == "__main__":
    main()
