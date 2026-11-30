"""Suoni della trasmissione nel sonno (cutscene "sogno"): fruscio e ronzio del nastro, rintocco di campana.
Niente voce: il messaggio si legge nei sottotitoli.

    python tools/suoni_sogno.py      scrive godot/audio/sogno/fondo.wav e campana.wav
"""
import os
import wave

import numpy as np

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "audio", "sogno")
rng = np.random.default_rng(1985)


def scrivi(name, x, peak):
    m = np.max(np.abs(x)) or 1.0
    d = (x / m * peak * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(d.tobytes())
    print("%-12s %5.2f s" % (name, len(x) / RATE))


def banda(x, low, high):
    f = np.fft.rfft(x)
    hz = np.fft.rfftfreq(len(x), 1.0 / RATE)
    g = np.clip((hz - low * 0.6) / (low * 0.4), 0, 1) * np.clip((high * 1.3 - hz) / (high * 0.3), 0, 1)
    return np.fft.irfft(f * g, len(x))


def fondo(seconds=46.0):
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    hiss = banda(rng.normal(0, 1, n), 1500.0, 7000.0) * 0.16
    hum = 0.22 * np.sin(2 * np.pi * 50 * t) + 0.09 * np.sin(2 * np.pi * 100 * t) + 0.05 * np.sin(2 * np.pi * 150 * t)
    drone = 0.16 * np.sin(2 * np.pi * 61.5 * t) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.13 * t)) \
        + 0.1 * np.sin(2 * np.pi * 87.2 * t + np.sin(2 * np.pi * 0.31 * t) * 3)
    x = hiss * (0.8 + 0.2 * np.sin(2 * np.pi * 0.7 * t)) + hum + drone
    for _ in range(90):        # scariche
        a = int(rng.integers(0, n - 2000))
        ln = int(rng.integers(40, 900))
        x[a:a + ln] += rng.normal(0, rng.uniform(0.15, 0.7), ln) * np.linspace(1, 0, ln)
    x[:RATE // 4] *= np.linspace(0, 1, RATE // 4)
    return x


def campana(seconds=4.5):
    t = np.arange(int(seconds * RATE)) / RATE
    x = np.zeros_like(t)
    for ratio, gain, decay in ((0.5, 0.7, 3.8), (1.0, 1.0, 2.6), (1.19, 0.55, 2.0), (1.56, 0.35, 1.6),
                               (2.0, 0.45, 1.3), (2.74, 0.25, 0.8), (3.76, 0.16, 0.5)):
        x += gain * np.sin(2 * np.pi * 196.0 * ratio * t + ratio) * np.exp(-t / decay * 1.6)
    x[:120] *= np.linspace(0, 1, 120)
    x[-RATE // 3:] *= np.linspace(1, 0, RATE // 3)
    return banda(x, 70.0, 3200.0) + banda(rng.normal(0, 1, len(t)), 800.0, 4000.0) * 0.02


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    scrivi("fondo.wav", fondo(), 0.55)
    scrivi("campana.wav", campana(), 0.7)
