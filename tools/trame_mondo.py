"""Le trame DIPINTE degli edifici e dei grandi oggetti del mondo, sorelle di quelle del rituale (tools/trame_rituale.py):
segni grandi, a pochi toni, che da lontano si leggono come usura. Una sola immagine, un materiale per canale:
  R pietra   (macchie, colature, crepe e scheggiature)
  G legno    (venature lungo X, nodi, giunti fra le assi ogni 32 punti lungo Y)
  B intonaco (chiazze larghe, crepe sottili, scrostature)
  A paglia   (fili lungo Y, ciuffi piu' scuri)
Si ripetono senza cuciture. Grigio 128 = colore intatto; piu' scuro scurisce, piu' chiaro schiarisce.
Uso: python tools/trame_mondo.py"""
import os

import numpy as np
from PIL import Image

N = 128
OUT = os.path.join(os.path.dirname(__file__), "..", "godot", "assets", "trame")
rng = np.random.default_rng(2026)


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
    big = waves(5.0)
    img[big > 0.64] = 142
    img[big > 0.80] = 152
    img[big < 0.38] = 114
    img[big < 0.22] = 102
    mid = waves(12.0)
    img[(mid > 0.75) & (big > 0.4)] += 9
    img[(mid < 0.26) & (big < 0.65)] -= 10
    for _ in range(20):      # colature
        x, y = rng.integers(0, N), rng.integers(0, N)
        long = int(rng.integers(10, 34))
        for i in range(long):
            img[(y + i) % N, x] -= 16 * (1.0 - i / long)
    for _ in range(9):       # crepe, con il filo chiaro sotto
        stroke(img, rng.uniform(0, N), rng.uniform(0, N), rng.uniform(0, 6.3), int(rng.integers(10, 30)), 78, 150)
    for _ in range(14):      # scheggiature
        x, y = int(rng.integers(0, N)), int(rng.integers(0, N))
        w, h = int(rng.integers(2, 6)), int(rng.integers(1, 3))
        for i in range(w):
            for j in range(h):
                img[(y + j) % N, (x + i) % N] = 152
            img[(y + h) % N, (x + i) % N] = 100
    return img


def wood():
    img = np.full((N, N), 128.0)
    # venature: bande lunghe lungo X, strette lungo Y
    grain = waves(9.0, (1.0, 9.0))
    img += (grain - 0.5) * 34
    fine = waves(26.0, (1.0, 12.0))
    img[fine > 0.72] -= 12
    img[fine < 0.25] += 8
    # quattro assi: ogni asse ha il suo tono, e fra un'asse e l'altra un giunto scuro con il filo di luce
    for k in range(4):
        y0 = k * 32
        img[y0 + 1:y0 + 32] += rng.uniform(-9, 9)
        img[y0, :] = 76
        img[(y0 + 1) % N, :] = np.minimum(img[(y0 + 1) % N, :] + 14, 160)
        # le teste delle assi sfalsate: un taglio verticale per asse
        xc = int(rng.integers(0, N))
        img[y0 + 1:y0 + 32, xc] = 84
        img[y0 + 1:y0 + 32, (xc + 1) % N] = 146
    # nodi: ovali scuri con l'alone che piega le venature
    for _ in range(7):
        cx, cy = rng.uniform(0, N), rng.uniform(0, N)
        rx, ry = rng.uniform(3.0, 5.5), rng.uniform(1.6, 2.6)
        for yy in range(-8, 9):
            for xx in range(-14, 15):
                d = (xx / rx) ** 2 + (yy / ry) ** 2
                px, py = int(cx + xx) % N, int(cy + yy) % N
                if d < 1.0:
                    img[py, px] = 82
                elif d < 3.2:
                    img[py, px] -= 10 * (3.2 - d)
    # graffi e tarli
    for _ in range(18):
        stroke(img, rng.uniform(0, N), rng.uniform(0, N), rng.uniform(-0.15, 0.15), int(rng.integers(6, 18)), 104, None, 0.08)
    for _ in range(16):
        x, y = int(rng.integers(0, N)), int(rng.integers(0, N))
        img[y, x] = 70
    return img


def plaster():
    img = np.full((N, N), 128.0)
    big = waves(4.0)
    img[big > 0.62] = 140
    img[big > 0.80] = 148
    img[big < 0.36] = 116
    img[big < 0.2] = 106
    for _ in range(24):      # colature di pioggia dall'alto
        x, y = rng.integers(0, N), rng.integers(0, N)
        long = int(rng.integers(14, 44))
        for i in range(long):
            img[(y + i) % N, x] -= 11 * (1.0 - i / long)
            if i < long * 0.3:
                img[(y + i) % N, (x + 1) % N] -= 6
    for _ in range(8):       # crepe sottili
        stroke(img, rng.uniform(0, N), rng.uniform(0, N), rng.uniform(0, 6.3), int(rng.integers(8, 24)), 90, None, 0.7)
    for _ in range(6):       # scrostature: l'intonaco e' caduto e si vede il sotto, piu' scuro, con il bordo chiaro
        cx, cy = rng.uniform(0, N), rng.uniform(0, N)
        rx, ry = rng.uniform(3, 8), rng.uniform(2, 5)
        for yy in range(-7, 8):
            for xx in range(-10, 11):
                d = (xx / rx) ** 2 + (yy / ry) ** 2 + rng.uniform(-0.25, 0.25)
                px, py = int(cx + xx) % N, int(cy + yy) % N
                if d < 1.0:
                    img[py, px] = 100
                elif d < 1.35:
                    img[py, px] = 146
    return img


def straw():
    img = np.full((N, N), 128.0)
    bands = waves(10.0, (10.0, 1.0))       # ciuffi lunghi lungo Y
    img += (bands - 0.5) * 30
    rows = waves(5.0, (1.0, 0.4))           # le file legate, piu' scure in basso
    img -= np.clip(rows - 0.65, 0, 1) * 40
    for _ in range(120):     # fili singoli
        stroke(img, rng.uniform(0, N), rng.uniform(0, N), np.pi / 2 + rng.uniform(-0.2, 0.2), int(rng.integers(5, 16)),
               float(rng.choice([96, 150, 158])), None, 0.06)
    return img


os.makedirs(OUT, exist_ok=True)
chans = []
for name, img in [("pietra", stone()), ("legno", wood()), ("intonaco", plaster()), ("paglia", straw())]:
    ch = np.clip(np.round(img / 6.0) * 6.0, 0, 255).astype(np.uint8)
    print(name, ch.min(), ch.max(), round(float(ch.mean()), 1))
    chans.append(ch)
Image.fromarray(np.dstack(chans), "RGBA").save(os.path.join(OUT, "mondo.png"))
# anteprima per gli occhi: i quattro canali in fila, in grigio
Image.fromarray(np.hstack(chans), "L").save(os.path.join(OUT, "..", "..", "..", "tools", "trame_mondo_anteprima.png"))
