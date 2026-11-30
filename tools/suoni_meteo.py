"""Suoni del meteo: pioggia (da ripetere senza stacchi) e tuono.

    python tools/suoni_meteo.py      scrive godot/audio/meteo/pioggia.wav e tuono.wav
"""
import os
import wave

import numpy as np

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "audio", "meteo")
rng = np.random.default_rng(7)


def scrivi(name, x, peak):
    d = (x / (np.max(np.abs(x)) or 1.0) * peak * 32767).astype(np.int16)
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


def pioggia(seconds=8.0, overlap=0.5):
    n = int((seconds + overlap) * RATE)
    x = banda(rng.normal(0, 1, n), 500.0, 6500.0) * 0.55 + banda(rng.normal(0, 1, n), 80.0, 600.0) * 0.5
    for _ in range(int(seconds * 55)):      # le gocce vicine
        a = int(rng.integers(0, n - 400))
        ln = int(rng.integers(60, 320))
        x[a:a + ln] += np.sin(np.arange(ln) * rng.uniform(0.35, 1.3)) * np.exp(-np.arange(ln) / (ln * 0.25)) * rng.uniform(0.15, 0.7)
    # la coda sfuma nell'inizio: ripetendo non si sente lo stacco
    k = int(overlap * RATE)
    ramp = np.linspace(0, 1, k)
    y = x[:n - k].copy()
    y[:k] = x[:k] * ramp + x[n - k:] * (1 - ramp)
    return y


def tuono(seconds=4.5):
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    rombo = banda(rng.normal(0, 1, n), 25.0, 220.0)
    onde = 0.6 + 0.4 * np.sin(2 * np.pi * 2.3 * t + 3 * np.sin(2 * np.pi * 0.7 * t))
    x = rombo * onde * np.exp(-t / 1.5) * 3.0
    x += banda(rng.normal(0, 1, n), 200.0, 2500.0) * np.exp(-t / 0.16) * 1.1      # lo schiocco
    x[:60] *= np.linspace(0, 1, 60)
    x[-RATE // 2:] *= np.linspace(1, 0, RATE // 2)
    return x


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    scrivi("pioggia.wav", pioggia(), 0.5)
    scrivi("tuono.wav", tuono(), 0.9)
