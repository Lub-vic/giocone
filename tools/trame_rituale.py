"""Le trame DIPINTE del rituale (pietra e stoffa): macchie larghe a pochi toni, colature, crepe e scheggiature,
tracciate una per una. Non e' rumore: sono segni grandi, che da lontano si leggono come usura. Si ripetono senza cuciture.
Il grigio 128 lascia il colore com'e'; piu' scuro scurisce, piu' chiaro schiarisce.   Uso: python tools/trame_rituale.py"""
import os

import numpy as np
from PIL import Image

N = 96
OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "assets", "rituale")
rng = np.random.default_rng(1992)


def waves(cut, stretch=(1.0, 1.0)):
    """macchie morbide che si ripetono senza cuciture (rumore filtrato in frequenza), da 0 a 1"""
    spec = np.fft.fft2(rng.standard_normal((N, N)))
    fy = np.fft.fftfreq(N)[:, None] * N * stretch[0]
    fx = np.fft.fftfreq(N)[None, :] * N * stretch[1]
    out = np.real(np.fft.ifft2(spec * np.exp(-(fx ** 2 + fy ** 2) / (cut ** 2))))
    out -= out.min()
    return out / out.max()


def stroke(img, x, y, way, long, value, bright=None, wander=0.5):
    """un segno a mano libera; "bright" e' il filo di luce accanto (lo spigolo della crepa)"""
    for _ in range(long):
        xi, yi = int(x) % N, int(y) % N
        img[yi, xi] = value
        if bright is not None:
            img[(yi + 1) % N, xi] = bright
        way += rng.uniform(-wander, wander)
        x += np.cos(way)
        y += np.sin(way)


def stone():
    img = np.full((N, N), 128.0)
    big = waves(4.5)
    img[big > 0.62] = 146
    img[big > 0.78] = 160
    img[big < 0.40] = 110
    img[big < 0.24] = 94
    mid = waves(11.0)
    img[(mid > 0.74) & (big > 0.4)] += 12
    img[(mid < 0.27) & (big < 0.65)] -= 14
    # le colature: strisce scure che scendono dall'alto (in immagine, y cresce verso il basso)
    for _ in range(22):
        x, y = rng.integers(0, N), rng.integers(0, N)
        long = int(rng.integers(9, 30))
        for i in range(long):
            wide = 2 if i < long * 0.4 else 1
            for w in range(wide):
                img[(y + i) % N, (x + w) % N] -= 24 * (1.0 - i / long)
    # le crepe, con il filo chiaro sotto
    for _ in range(11):
        stroke(img, rng.uniform(0, N), rng.uniform(0, N), rng.uniform(0, 6.3), int(rng.integers(9, 28)), 56, 164)
    # le scheggiature: piccoli gradini chiari con l'ombra
    for _ in range(16):
        x, y = int(rng.integers(0, N)), int(rng.integers(0, N))
        w, h = int(rng.integers(2, 6)), int(rng.integers(1, 3))
        for i in range(w):
            for j in range(h):
                img[(y + j) % N, (x + i) % N] = 170
            img[(y + h) % N, (x + i) % N] = 82
    # i buchi
    for _ in range(14):
        x, y = int(rng.integers(0, N)), int(rng.integers(0, N))
        img[y, x] = 66
        img[y, (x + 1) % N] = 78
    return img


def cloth():
    img = np.full((N, N), 128.0)
    # le pieghe: bande verticali larghe, con il filo di luce da un lato e l'ombra dall'altro
    folds = waves(7.0, (7.0, 1.0))
    img[folds > 0.60] = 148
    img[folds > 0.76] = 164
    img[folds < 0.40] = 104
    img[folds < 0.24] = 84
    stain = waves(6.0)
    img[stain > 0.72] -= 18
    img[stain < 0.2] += 10
    # gli strappi ricuciti e le lise
    for _ in range(9):
        x, y = int(rng.integers(0, N)), int(rng.integers(0, N))
        for i in range(int(rng.integers(5, 11))):
            img[(y + i) % N, x] = 70
            if i % 2 == 0:
                img[(y + i) % N, (x + 1) % N] = 168
                img[(y + i) % N, (x - 1) % N] = 168
    for _ in range(26):
        stroke(img, rng.uniform(0, N), rng.uniform(0, N), np.pi / 2, int(rng.integers(3, 9)), 160, None, 0.15)
    return img


os.makedirs(OUT, exist_ok=True)
for name, img in [("pietra", stone()), ("stoffa", cloth())]:
    out = np.clip(np.round(img / 9.0) * 9.0, 0, 255).astype(np.uint8)
    Image.fromarray(out, "L").save(os.path.join(OUT, name + ".png"))
    print(name, out.min(), out.max(), round(float(out.mean()), 1))
