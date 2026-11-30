"""I suoni del rituale, sintetizzati qui: tre rintocchi (uno per parola), l'errore, il colpo di tosse, il vento della
collina, il risveglio della terra e la rincorsa finale. Nessuna voce.  Uso: python tools/suoni_rituale.py"""
import os
import wave

import numpy as np

RATE = 32000
OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "audio", "rituale")
rng = np.random.default_rng(1992)


def t_of(sec):
    return np.arange(int(sec * RATE)) / RATE


def band(sig, lo, hi):
    spec = np.fft.rfft(sig)
    freq = np.fft.rfftfreq(len(sig), 1 / RATE)
    keep = 1 / (1 + (lo / np.maximum(freq, 1.0)) ** 4) / (1 + (freq / hi) ** 4)
    return np.fft.irfft(spec * keep, len(sig))


def noise(sec, lo, hi):
    s = band(rng.standard_normal(int(sec * RATE)), lo, hi)
    return s / (np.abs(s).max() + 1e-9)


def save(name, sig, peak=0.8):
    sig = sig / (np.abs(sig).max() + 1e-9) * peak
    fade = int(0.01 * RATE)
    sig[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(os.path.join(OUT, name), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((sig * 32767).astype(np.int16).tobytes())
    print(name, "%.2f s" % (len(sig) / RATE))


def bell(freq, sec=1.3):
    t = t_of(sec)
    out = np.zeros_like(t)
    for mult, amp, fall in [(0.5, 0.35, 1.6), (1.0, 1.0, 2.6), (1.19, 0.45, 3.4), (2.0, 0.3, 4.5), (2.74, 0.18, 6.0)]:
        out += amp * np.sin(2 * np.pi * freq * mult * t + mult) * np.exp(-fall * t)
    return out * np.minimum(t / 0.006, 1.0)


def cough():
    out = np.zeros(int(1.5 * RATE))
    for start, length, low, gain in [(0.02, 0.3, 160.0, 1.0), (0.42, 0.36, 140.0, 0.85), (0.9, 0.2, 180.0, 0.4)]:
        t = t_of(length)
        env = np.minimum(t / 0.012, 1.0) * np.exp(-t * 11.0)
        puff = noise(length, 300, 2400) + 0.55 * noise(length, 90, 600)
        chest = np.sin(2 * np.pi * (low * t - 120 * t * t)) * np.exp(-t * 16.0)
        a = int(start * RATE)
        out[a:a + len(t)] += gain * (puff * env + chest * 0.8)
    return out


def wind():
    sec = 12.0
    t = t_of(sec)
    swell = 0.65 + 0.35 * np.sin(2 * np.pi * t / 6.0) * np.sin(2 * np.pi * t / 4.0 + 1.0)
    low = noise(sec, 60, 420) * swell
    whistle = noise(sec, 700, 950) * (0.5 + 0.5 * np.sin(2 * np.pi * t / 4.0)) * 0.16
    drone = 0.2 * np.sin(2 * np.pi * 55.0 * t) + 0.12 * np.sin(2 * np.pi * 82.5 * t)
    out = low + whistle + drone
    n = int(0.8 * RATE)      # il giro si chiude senza stacco
    out[:n] = out[:n] * np.linspace(0, 1, n) + out[-n:] * np.linspace(1, 0, n)
    return out[:-n]


def awakening():
    sec = 6.0
    t = t_of(sec)
    rise = np.minimum(t / 2.2, 1.0) * np.minimum((sec - t) / 1.5, 1.0)
    quake = noise(sec, 25, 130) * 1.2
    moan = sum(np.sin(2 * np.pi * np.cumsum(f * (1 + 0.04 * np.sin(2 * np.pi * (0.7 + i * 0.3) * t) + 0.06 * t / sec)) / RATE)
               for i, f in enumerate([98.0, 103.5, 146.0, 155.0])) * 0.16
    cracks = np.zeros_like(t)
    for at in rng.uniform(0.2, 4.8, 26):
        a = int(at * RATE)
        n = int(rng.uniform(0.02, 0.09) * RATE)
        cracks[a:a + n] += noise(n / RATE, 400, 3500)[:n] * np.exp(-np.linspace(0, 5, n)) * rng.uniform(0.2, 0.6)
    return (quake + moan + cracks) * rise


def rush():
    sec = 4.2
    t = t_of(sec)
    k = t / sec
    roar = noise(sec, 80, 600) * (0.2 + k ** 1.6)
    hiss = noise(sec, 900, 3200) * k ** 3 * 0.55
    howl = np.sin(2 * np.pi * np.cumsum(70 + 260 * k ** 2) / RATE) * 0.35 * k
    pulse = 0.8 + 0.2 * np.sin(2 * np.pi * np.cumsum(5 + 14 * k) / RATE)
    return (roar + hiss + howl) * pulse * np.minimum((sec - t) / 0.25, 1.0)


os.makedirs(OUT, exist_ok=True)
for i, f in enumerate([220.0, 261.6, 311.1]):
    save("parola%d.wav" % (i + 1), bell(f), 0.7)
buzz = bell(116.5, 1.0) + bell(123.5, 1.0) + 0.4 * noise(1.0, 60, 300) * np.exp(-t_of(1.0) * 4)
save("errore.wav", buzz, 0.75)
save("tosse.wav", cough(), 0.9)
save("fondo.wav", wind(), 0.5)
save("risveglio.wav", awakening(), 0.85)
save("rincorsa.wav", rush(), 0.9)
