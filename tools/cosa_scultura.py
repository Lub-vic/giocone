"""LA COSA, il colosso della palude (Atto IV, STORIA.md «L'ospite della vetta»): l'husky della vetta diventato enorme.
La testa e la maschera bianca e nera si riconoscono ancora; il resto e' fatto di quello che ha assimilato: un braccio di
scheletro al posto di una zampa davanti, una gamba di morto piegata al contrario dietro, due gambe in armatura che
penzolano dalla pancia, il pelo ritto della schiena fatto di penne nere di corvo, un fianco aperto con costole e facce
che premono, la coda di vertebre che finisce in una mano. BOZZA per il giudizio dell'utente.
Scultura da campo di distanza come il Gargoyle (tools/gargoyle_scultura.py), facce vere a pochi poligoni.
Scrive godot/assets/boss/cosa_lowpoly.glb.  Uso: python tools/cosa_scultura.py [--poli=1.0]
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np
from scipy.ndimage import map_coordinates

POLI = float(next((a.split("=")[1] for a in sys.argv if a.startswith("--poli=")), "1.0"))
OUT = Path(__file__).resolve().parents[1] / "godot" / "assets" / "boss" / "cosa_lowpoly.glb"
VOX = 0.11 / POLI
rng = np.random.default_rng(11)


def V(*a):
    return np.array(a, dtype=float)


# ------------------------------------------------------------------ campo di distanza (come il Gargoyle)
class Layer:
    pass


def make_layer(lo, hi, vox):
    L = Layer()
    L.LO, L.HI, L.VOX = np.array(lo, dtype=float), np.array(hi, dtype=float), vox
    L.N = np.ceil((L.HI - L.LO) / vox).astype(int) + 1
    L.AX = [L.LO[i] + np.arange(L.N[i]) * vox for i in range(3)]
    L.F = np.full(L.N, 1.0, dtype=np.float32)
    L.TAG = np.zeros(L.N, dtype=np.float32)      # 0 pelo, 1 carne viva, 2 pelle di morto
    return L


def select(L):
    global LO, HI, GV, N, AX, F, TAG
    LO, HI, GV, N, AX, F, TAG = L.LO, L.HI, L.VOX, L.N, L.AX, L.F, L.TAG


def _box(lo, hi, pad):
    sl = []
    for i in range(3):
        a = max(0, int((lo[i] - pad - LO[i]) / GV))
        b = min(N[i], int((hi[i] + pad - LO[i]) / GV) + 2)
        sl.append(slice(a, max(a, b)))
    return tuple(sl)


def _grid(sl):
    return np.meshgrid(AX[0][sl[0]], AX[1][sl[1]], AX[2][sl[2]], indexing="ij", sparse=True)


def _smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b + (a - b) * h - k * h * (1.0 - h)


def _put(sl, d, k, sub, tag):
    if any(s.start >= s.stop for s in sl):
        return
    cur = F[sl]
    F[sl] = -_smin(-cur, d, k) if sub else _smin(cur, d, k)
    if tag:
        TAG[sl] = np.where(d < 0.06, np.maximum(TAG[sl], tag), TAG[sl])


def cone(a, b, ra, rb, k=0.06, sub=False, tag=0.0):
    a, b = V(*a), V(*b)
    r = max(ra, rb)
    sl = _box(np.minimum(a, b) - r, np.maximum(a, b) + r, k + 0.05)
    x, y, z = _grid(sl)
    ab = b - a
    L2 = float(ab @ ab) or 1e-9
    t = np.clip(((x - a[0]) * ab[0] + (y - a[1]) * ab[1] + (z - a[2]) * ab[2]) / L2, 0.0, 1.0)
    d = np.sqrt((x - a[0] - t * ab[0]) ** 2 + (y - a[1] - t * ab[1]) ** 2 + (z - a[2] - t * ab[2]) ** 2) - (ra + (rb - ra) * t)
    _put(sl, d.astype(np.float32), k, sub, tag)


def chain(pts, radii, k=0.06, sub=False, tag=0.0):
    for i in range(len(pts) - 1):
        cone(pts[i], pts[i + 1], radii[i], radii[i + 1], k, sub, tag)


def egg(c, r, k=0.06, sub=False, tag=0.0, R=None):
    c, r = V(*c), V(*r)
    R = np.eye(3) if R is None else R
    m = float(r.max())
    sl = _box(c - m, c + m, k + 0.05)
    x, y, z = _grid(sl)
    px, py, pz = x - c[0], y - c[1], z - c[2]
    qx = R[0, 0] * px + R[1, 0] * py + R[2, 0] * pz
    qy = R[0, 1] * px + R[1, 1] * py + R[2, 1] * pz
    qz = R[0, 2] * px + R[1, 2] * py + R[2, 2] * pz
    k0 = np.sqrt((qx / r[0]) ** 2 + (qy / r[1]) ** 2 + (qz / r[2]) ** 2)
    k1 = np.sqrt((qx / r[0] ** 2) ** 2 + (qy / r[1] ** 2) ** 2 + (qz / r[2] ** 2) ** 2) + 1e-9
    _put(sl, (k0 * (k0 - 1.0) / k1).astype(np.float32), k, sub, tag)


def rot(yaw=0.0, pitch=0.0, roll=0.0):
    cy, sy, cp, sp, cr, sr = np.cos(yaw), np.sin(yaw), np.cos(pitch), np.sin(pitch), np.cos(roll), np.sin(roll)
    Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    X = np.array([[1, 0, 0], [0, cp, -sp], [0, sp, cp]])
    Z = np.array([[cr, -sr, 0], [sr, cr, 0], [0, 0, 1]])
    return Y @ X @ Z


# ------------------------------------------------------------------ pezzi a tubo (ossa, penne, denti, armature)
parts = {}


def add_mesh(name, verts, faces, cols):
    p = parts.setdefault(name, [[], [], [], 0])
    p[0].append(np.asarray(verts, dtype=np.float32))
    p[1].append(np.asarray(faces, dtype=np.uint32) + p[3])
    p[2].append(np.asarray(cols, dtype=np.float32))
    p[3] += len(verts)


def spline(pts, n):
    P = [V(*p) for p in pts]
    P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]
    out = []
    segs = len(P) - 3
    for i in range(n + 1):
        u = i / n * segs
        s = min(int(u), segs - 1)
        t = u - s
        p0, p1, p2, p3 = P[s:s + 4]
        out.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    return out


def tube(name, pts, radii, col, sides=5, n=3, tip=None):
    path = spline(pts, n) if len(pts) > 2 else [V(*pts[0]) + (V(*pts[1]) - V(*pts[0])) * i / n for i in range(n + 1)]
    verts, cols, faces = [], [], []
    normal = None
    for i, c in enumerate(path):
        d = path[min(i + 1, n)] - path[max(i - 1, 0)]
        d = d / (np.linalg.norm(d) + 1e-9)
        if normal is None:
            normal = np.cross(d, V(0, 1, 0) if abs(d[1]) < 0.9 else V(1, 0, 0))
        normal = normal - d * (normal @ d)
        normal /= np.linalg.norm(normal) + 1e-9
        side = np.cross(d, normal)
        t = i / n
        r = np.interp(t, np.linspace(0, 1, len(radii)), radii)
        shade = V(*col) if tip is None else V(*col) + (V(*tip) - V(*col)) * t
        for j in range(sides):
            a = 2 * np.pi * j / sides
            verts.append(c + normal * np.cos(a) * r + side * np.sin(a) * r)
            cols.append(np.append(shade * rng.uniform(0.92, 1.08), 1.0))
    for i in range(n):
        for j in range(sides):
            a, b = i * sides + j, i * sides + (j + 1) % sides
            c, d = a + sides, b + sides
            faces += [[a, c, b], [b, c, d]]
    for end, ring in ((0, 0), (1, n)):
        centre = len(verts)
        verts.append(path[0 if end == 0 else n])
        cols.append(cols[ring * sides])
        for j in range(sides):
            a, b = ring * sides + j, ring * sides + (j + 1) % sides
            faces.append([centre, a, b] if end == 0 else [centre, b, a])
    add_mesh(name, verts, faces, cols)


# ------------------------------------------------------------------ colori (sRGB)
FUR_DARK = (0.20, 0.21, 0.24)
FUR_GREY = (0.42, 0.43, 0.46)
FUR_WHITE = (0.80, 0.79, 0.75)
FLESH = (0.45, 0.13, 0.14)
DEAD = (0.38, 0.42, 0.33)
BONE = (0.72, 0.68, 0.57)
FEATHER = (0.06, 0.06, 0.08)
RUST = (0.33, 0.20, 0.13)
STEEL = (0.24, 0.25, 0.28)
EYE = (0.55, 0.85, 1.0)
MOUTH = (0.05, 0.01, 0.02)

# la testa: guarda verso +z, il muso un po' abbassato e girato
HC = V(0.15, 2.25, 2.05)
HR = rot(0.22, 0.18, -0.08)


def H(x, y, z):
    return HC + HR @ V(x, y, z)


# ------------------------------------------------------------------ il corpo
def body():
    # il tronco: gobba alle spalle, schiena che cede, bacino basso e storto
    spine = [(0.0, 1.55, -1.75), (0.05, 1.70, -1.0), (-0.05, 1.55, -0.2), (0.05, 1.95, 0.75), (0.12, 2.15, 1.45)]
    radii = [0.62, 0.72, 0.78, 0.90, 0.62]
    for i in range(len(spine) - 1):
        cone(spine[i], spine[i + 1], radii[i], radii[i + 1], 0.25)
    egg((0.0, 1.35, 0.6), (0.85, 0.75, 0.8), 0.3)                         # il petto, gonfio
    egg((0.1, 1.15, -0.5), (0.7, 0.5, 0.9), 0.3)                          # la pancia che pende
    # il collo e la gorgiera di pelo
    cone((0.08, 2.05, 1.2), H(0, -0.15, -0.25), 0.6, 0.42, 0.2)
    for a in np.linspace(-1.2, 1.2, 7):
        b = H(np.sin(a) * 0.45, -0.35, -0.35 + np.cos(a) * 0.05)
        cone(b, b + V(np.sin(a) * 0.35, -0.25, -0.15), 0.18, 0.05, 0.08)
    # il fianco aperto (destra): una ferita lunga, dentro carne
    egg((0.82, 1.45, -0.1), (0.32, 0.5, 0.75), 0.08, sub=True)
    egg((0.62, 1.45, -0.1), (0.28, 0.45, 0.7), 0.1, tag=1.0)
    # bitorzoli: cose sotto la pelle che non sono del cane
    for c, r in (((-0.65, 1.9, -0.6), 0.28), ((-0.55, 1.3, 0.9), 0.22), ((0.35, 2.15, -1.2), 0.24), ((-0.3, 1.0, -1.4), 0.2)):
        egg(c, (r, r * 0.8, r), 0.12)


def head():
    def e(x, y, z, r, k=0.08, sub=False, tag=0.0):
        egg(H(x, y, z), r, k, sub, tag, HR)

    e(0, 0, 0, (0.46, 0.40, 0.48), 0.1)                     # il cranio
    cone(H(0, -0.06, 0.25), H(0, -0.16, 0.85), 0.27, 0.15, 0.1)   # il muso
    e(0, -0.08, 0.86, (0.09, 0.07, 0.07), 0.03)             # il tartufo
    e(0, -0.28, 0.6, (0.22, 0.1, 0.32), 0.05)               # la mandibola, appena aperta
    e(0, -0.2, 0.55, (0.18, 0.06, 0.34), 0.03, sub=True)    # la bocca
    for s in (-1, 1):                                        # le orecchie: dritte, una spezzata
        top = H(s * 0.28, 0.62 if s > 0 else 0.42, -0.05 if s > 0 else 0.1)
        cone(H(s * 0.25, 0.25, -0.05), top, 0.16, 0.03, 0.05)
        e(s * 0.17, 0.08, 0.33, (0.07, 0.05, 0.06), 0.02, sub=True)   # le orbite
    # una seconda bocca, di lato al collo: come se dentro ci fosse un altro muso che spinge
    egg(H(-0.42, -0.35, -0.2), (0.2, 0.14, 0.2), 0.05, sub=True, R=HR)
    egg(H(-0.36, -0.35, -0.2), (0.18, 0.12, 0.18), 0.08, tag=1.0, R=HR)


def trapped(c, d, r):
    """una faccia di morto che preme dalla carne"""
    c, d = V(*c), V(*d)
    d /= np.linalg.norm(d)
    R = rot(np.arctan2(d[0], d[2]), -np.arcsin(d[1]), rng.uniform(-0.4, 0.4))
    P = lambda x, y, z: c + R @ (V(x, y, z) * r)
    egg(P(0, 0, 0), (r * 0.75, r * 0.95, r * 0.6), 0.04, tag=2.0, R=R)
    for s in (-1, 1):
        egg(P(s * 0.32, 0.15, 0.48), (r * 0.18, r * 0.15, r * 0.25), 0.02, sub=True, R=R)
    egg(P(0, -0.45, 0.45), (r * 0.25, r * 0.3, r * 0.3), 0.02, sub=True, R=R)


# ------------------------------------------------------------------ le zampe (le sue e quelle prese)
def legs():
    # davanti a sinistra: la sua zampa, enorme
    chain([(-0.55, 1.4, 1.0), (-0.75, 0.75, 1.15), (-0.72, 0.28, 1.0), (-0.75, 0.1, 1.25)], [0.36, 0.26, 0.2, 0.22], 0.12)
    egg((-0.75, 0.1, 1.3), (0.26, 0.12, 0.3), 0.08)
    # dietro a destra: la sua, col garretto
    chain([(0.5, 1.4, -1.6), (0.62, 0.85, -1.25), (0.6, 0.35, -1.75), (0.62, 0.1, -1.6)], [0.45, 0.3, 0.2, 0.2], 0.12)
    egg((0.62, 0.1, -1.55), (0.24, 0.11, 0.3), 0.08)
    # dietro a sinistra: una gamba di morto, piegata al contrario, con la pelle grigio-verde
    chain([(-0.5, 1.25, -1.5), (-0.85, 0.65, -2.05), (-0.8, 0.12, -1.6)], [0.3, 0.2, 0.14], 0.08, tag=2.0)
    egg((-0.8, 0.07, -1.5), (0.13, 0.08, 0.26), 0.04, tag=2.0)


def taken():
    """i pezzi assimilati che restano a tubo: ossa, penne, armature"""
    # davanti a destra: un braccio di scheletro enorme fa da zampa, la mano aperta a terra
    sh = V(0.62, 1.5, 0.95)
    el = V(1.25, 0.85, 1.25)
    wr = V(1.05, 0.2, 1.55)
    tube("ossa", [sh, el], [0.13, 0.11], BONE, 6, 1)
    egg(el, (0.13, 0.13, 0.13))       # il gomito: nel campo, si fonde
    for dx in (-0.06, 0.06):
        tube("ossa", [el + V(dx, 0, 0), wr + V(dx * 1.5, 0, 0)], [0.07, 0.06], BONE, 5, 1)
    for i, a in enumerate(np.linspace(-0.9, 0.9, 5)):
        k1 = wr + V(np.sin(a) * 0.22, -0.05, np.cos(a) * 0.22)
        k2 = k1 + V(np.sin(a) * 0.18, -0.12, np.cos(a) * 0.2)
        tube("ossa", [wr, k1, k2], [0.045, 0.035, 0.02], BONE, 4, 2)
    # due gambe in armatura che penzolano dalla pancia, senza toccare terra
    for x, z, sw in ((0.35, 0.0, 0.2), (-0.25, -0.6, -0.3)):
        top = V(x, 0.95, z)
        knee = top + V(sw, -0.45, 0.15)
        foot = knee + V(-sw * 0.3, -0.3, 0.25)
        tube("armatura", [top, knee], [0.13, 0.11], RUST, 6, 1)
        tube("armatura", [knee, foot], [0.11, 0.09], STEEL, 6, 1)
        tube("armatura", [knee - V(0, 0, 0.05), knee + V(0, 0, 0.12)], [0.15, 0.15], STEEL, 6, 1)
        tube("armatura", [foot, foot + V(0, -0.04, 0.22)], [0.09, 0.06], RUST, 5, 1)
    # il pelo ritto della schiena: penne nere di corvo, a ventaglio
    for i, z in enumerate(np.linspace(-1.6, 1.3, 15)):
        y = float(np.interp(z, [-1.75, -1.0, -0.2, 0.75, 1.45], [2.1, 2.35, 2.25, 2.75, 2.7]))
        for s in (-1, 1):
            if (i + (s > 0)) % 3 == 0:
                continue
            base = V(s * 0.18, y - 0.12, z)
            lean = V(s * rng.uniform(0.2, 0.5), rng.uniform(0.55, 0.95), rng.uniform(-0.35, -0.05))
            tube("penne", [base, base + lean * 0.5, base + lean + V(0, 0, -0.1)], [0.06, 0.04, 0.005], FEATHER, 4, 2)
    # le costole del fianco aperto, e una gabbia di uno scheletro dentro
    for z in np.linspace(-0.6, 0.45, 5):
        tube("ossa", [V(0.55, 1.95, z), V(1.05, 1.55, z + 0.08), V(0.95, 1.0, z + 0.05)], [0.05, 0.045, 0.03], BONE, 4, 3)
    # la coda: vertebre che si arricciano sulla schiena e finiscono in una mano
    tail = spline([(0.0, 1.75, -2.2), (0.1, 2.35, -2.7), (0.3, 3.0, -2.45), (0.25, 3.05, -1.85), (0.0, 2.75, -1.6)], 14)
    for i, p in enumerate(tail):
        r = 0.17 - i * 0.008
        tube("ossa", [p - V(0, 0, 0.0), p + (tail[min(i + 1, 14)] - p) * 0.75], [r, r * 0.8], BONE, 5, 1)
    end = tail[-1]
    for a in np.linspace(-0.8, 0.8, 4):
        tube("ossa", [end, end + V(np.sin(a) * 0.2, -0.12, 0.12), end + V(np.sin(a) * 0.32, -0.3, 0.2)], [0.035, 0.03, 0.015], BONE, 4, 2)
    # denti: troppi, su due file
    for row, y in ((0, -0.16), (1, -0.24)):
        for i, u in enumerate(np.linspace(-0.13, 0.13, 6)):
            a = H(u, y, 0.7 - abs(u) * 1.2)
            tube("denti", [a, a + HR @ V(0, -0.07 if row == 0 else 0.06, 0.01)], [0.03, 0.004], (0.85, 0.82, 0.7), 4, 1)
    # occhi: il blu del cane, acceso; e altri tre piu' piccoli lungo il collo, chiusi a meta'
    for s in (-1, 1):
        tube("occhi", [H(s * 0.17, 0.08, 0.36), H(s * 0.17, 0.08, 0.42)], [0.055, 0.045], EYE, 6, 1)
    for p in (H(-0.45, -0.1, -0.35), (-0.6, 2.15, 0.9), (-0.7, 1.85, 0.45)):
        tube("occhi", [V(*p), V(*p) + V(-0.06, 0, 0.03)], [0.04, 0.03], (0.95, 0.75, 0.35), 5, 1)


# ------------------------------------------------------------------ superficie e colori
def lattice_noise(p, scale, seed):
    q = p * scale + seed * 17.31
    i = np.floor(q).astype(np.int64)
    f = q - i
    f = f * f * (3 - 2 * f)

    def h(dx, dy, dz):
        n = (i[:, 0] + dx) * 374761393 + (i[:, 1] + dy) * 668265263 + (i[:, 2] + dz) * 1274126177
        n = (n ^ (n >> 13)) * 1103515245
        return ((n ^ (n >> 16)) & 0xFFFFFF) / 0xFFFFFF

    x00 = h(0, 0, 0) * (1 - f[:, 0]) + h(1, 0, 0) * f[:, 0]
    x10 = h(0, 1, 0) * (1 - f[:, 0]) + h(1, 1, 0) * f[:, 0]
    x01 = h(0, 0, 1) * (1 - f[:, 0]) + h(1, 0, 1) * f[:, 0]
    x11 = h(0, 1, 1) * (1 - f[:, 0]) + h(1, 1, 1) * f[:, 0]
    y0 = x00 * (1 - f[:, 1]) + x10 * f[:, 1]
    y1 = x01 * (1 - f[:, 1]) + x11 * f[:, 1]
    return y0 * (1 - f[:, 2]) + y1 * f[:, 2]


def surface_nets(F):
    inside = F < 0
    c = [inside[i:N[0] - 1 + i, j:N[1] - 1 + j, k:N[2] - 1 + k] for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    total = sum(x.astype(np.int8) for x in c)
    cells = np.argwhere((total > 0) & (total < 8))
    idx = np.full(N - 1, -1, dtype=np.int64)
    idx[tuple(cells.T)] = np.arange(len(cells))
    acc = np.zeros((len(cells), 3))
    cnt = np.zeros(len(cells))
    corners = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    for a in corners:
        for axis in range(3):
            if a[axis]:
                continue
            b = list(a)
            b[axis] = 1
            fa = F[tuple((cells + a).T)]
            fb = F[tuple((cells + b).T)]
            m = (fa < 0) != (fb < 0)
            t = fa[m] / (fa[m] - fb[m])
            p = np.tile(np.array(a, dtype=float), (m.sum(), 1))
            p[:, axis] = t
            acc[m] += p
            cnt[m] += 1
    verts = LO + (cells + acc / cnt[:, None]) * GV
    faces = []
    for axis in range(3):
        u, v = (axis + 1) % 3, (axis + 2) % 3
        sa = [slice(None)] * 3
        sb = [slice(None)] * 3
        sa[axis], sb[axis] = slice(0, -1), slice(1, None)
        cross = np.argwhere(inside[tuple(sa)] != inside[tuple(sb)])
        cross = cross[(cross[:, u] > 0) & (cross[:, v] > 0) & (cross[:, u] < N[u] - 1) & (cross[:, v] < N[v] - 1)]
        du = np.eye(3, dtype=int)[u]
        dv = np.eye(3, dtype=int)[v]
        q = [idx[tuple((cross - du - dv).T)], idx[tuple((cross - dv).T)], idx[tuple(cross.T)], idx[tuple((cross - du).T)]]
        flip = ~inside[tuple(cross.T)]
        q = np.stack(q, 1)
        q[flip] = q[flip][:, ::-1]
        faces.append(q[:, [0, 1, 2]])
        faces.append(q[:, [0, 2, 3]])
    return verts, np.concatenate(faces)


def sample(G, p):
    return map_coordinates(G, ((p - LO) / GV).T, order=1, mode="nearest")


def paint(verts, faces):
    fn = np.cross(verts[faces[:, 1]] - verts[faces[:, 0]], verts[faces[:, 2]] - verts[faces[:, 0]])
    nr = np.zeros_like(verts)
    for i in range(3):
        np.add.at(nr, faces[:, i], fn)
    nr /= np.linalg.norm(nr, axis=1, keepdims=True) + 1e-12
    occ = np.zeros(len(verts))
    for h, w in ((0.05, 6.0), (0.12, 3.0), (0.25, 1.2)):
        occ += np.clip(h - sample(F, verts + nr * h), 0, None) * w
    ao = np.clip(1.0 - occ * 0.8, 0.2, 1.0)
    tag = sample(TAG, verts)
    n1 = lattice_noise(verts, 3.0, 1)
    n2 = lattice_noise(verts, 11.0, 2)
    # il mantello dell'husky: scuro sopra, grigio sui fianchi, bianco sotto, sul petto e sulle zampe
    up = nr[:, 1]
    hl = (verts - HC) @ HR            # coordinate nella testa
    under = np.clip(-up * 1.6 + 0.2, 0, 1) + np.clip((0.9 - verts[:, 1]) * 1.2, 0, 1)
    chest = np.clip(1.0 - np.linalg.norm((verts - V(0.0, 1.3, 1.1)) / V(0.7, 0.6, 0.5), axis=1), 0, 1) * 1.5
    head_zone = np.linalg.norm(verts - HC, axis=1) < 0.95
    # la maschera: bianca sul muso, sulle guance e sopra gli occhi; scura sulla fronte in mezzo e dietro
    mask = np.clip((hl[:, 2] + 0.05) * 3.0, 0, 1) * np.clip(1.0 - np.abs(hl[:, 0]) * 0.6, 0, 1)
    brow_dark = np.clip(1.0 - np.abs(hl[:, 0]) / 0.09, 0, 1) * np.clip((hl[:, 1] - 0.0) * 4, 0, 1) * np.clip((0.45 - hl[:, 2]) * 3, 0, 1)
    white = np.clip(under + chest, 0, 1)
    white = np.where(head_zone, np.clip(mask + np.clip(-hl[:, 1] * 3, 0, 1), 0, 1) * (1 - brow_dark), white)
    grey = np.clip(1.0 - np.abs(up) * 1.4, 0, 1)
    col = np.array(FUR_DARK)[None] * (1 - grey[:, None]) + np.array(FUR_GREY)[None] * grey[:, None]
    col = col * (1 - white[:, None]) + np.array(FUR_WHITE)[None] * white[:, None]
    col = col * (0.85 + 0.25 * n1 + 0.15 * (n2 - 0.5))[:, None]
    # chiazze di pelo caduto: pelle livida
    bald = np.clip((lattice_noise(verts, 2.2, 7) - 0.7) * 6, 0, 1) * (1 - head_zone)
    col = col * (1 - 0.7 * bald[:, None]) + np.array((0.36, 0.25, 0.26))[None] * 0.7 * bald[:, None]
    # carne viva e pelle di morto
    flesh = np.clip(tag, 0, 1) * (tag < 1.5)
    dead = np.clip(tag - 1.0, 0, 1)
    col = col * (1 - flesh[:, None]) + np.array(FLESH)[None] * (0.7 + 0.5 * n2)[:, None] * flesh[:, None]
    col = col * (1 - dead[:, None]) + np.array(DEAD)[None] * (0.8 + 0.4 * n2)[:, None] * dead[:, None]
    # tartufo e labbra neri, bocca buia
    nose = np.clip(1.0 - np.linalg.norm(hl - V(0, -0.08, 0.86), axis=1) / 0.13, 0, 1) * head_zone
    col = col * (1 - nose[:, None]) + np.array((0.04, 0.04, 0.05))[None] * nose[:, None]
    hollow = np.clip((0.5 - ao) / 0.25, 0, 1)
    col *= (ao * (1.0 - 0.7 * hollow))[:, None]
    return verts, np.concatenate([np.clip(col, 0, 1), np.ones((len(col), 1))], 1)


def linear(c):
    out = c.copy()
    out[:, :3] = np.where(c[:, :3] <= 0.04045, c[:, :3] / 12.92, ((c[:, :3] + 0.055) / 1.055) ** 2.4)
    return out


def write_glb(path, meshes):
    blob = bytearray()
    views, accs, gm, nodes, mats = [], [], [], [], []

    def push(arr, target, ctype, kind, minmax=False):
        while len(blob) % 4:
            blob.append(0)
        data = arr.tobytes()
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data), "target": target})
        blob.extend(data)
        a = {"bufferView": len(views) - 1, "componentType": ctype, "count": len(arr) if kind != "SCALAR" else arr.size, "type": kind}
        if minmax:
            a["min"] = arr.min(0).tolist()
            a["max"] = arr.max(0).tolist()
        accs.append(a)
        return len(accs) - 1

    for name, (v, f, c) in meshes.items():
        # facce vere: ogni triangolo un solo colore (la media), un filo di variazione
        tone = 1.0 + (np.random.default_rng(3).random(len(f)) - 0.5) * 0.14
        c = np.repeat((c[f].mean(axis=1) * tone[:, None]).clip(0, 1)[:, None, :], 3, axis=1).reshape(-1, 4)
        c[:, 3] = 1.0
        v = v[f].reshape(-1, 3).astype(np.float32)
        f = np.arange(len(v), dtype=np.uint32).reshape(-1, 3)
        fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        nr = np.repeat(fn / (np.linalg.norm(fn, axis=1, keepdims=True) + 1e-12), 3, axis=0).astype(np.float32)
        mats.append({"name": name, "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.9}})
        prim = {"attributes": {"POSITION": push(v, 34962, 5126, "VEC3", True), "NORMAL": push(nr, 34962, 5126, "VEC3"),
                               "COLOR_0": push(linear(c).astype(np.float32), 34962, 5126, "VEC4")},
                "indices": push(f.reshape(-1), 34963, 5125, "SCALAR"), "material": len(mats) - 1}
        gm.append({"name": name, "primitives": [prim]})
        nodes.append({"name": name, "mesh": len(gm) - 1})
    while len(blob) % 4:
        blob.append(0)
    doc = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": gm,
           "materials": mats, "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    js = json.dumps(doc).encode()
    js += b" " * (-len(js) % 4)
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path, "wb") as fh:
        fh.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(blob)))
        fh.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
        fh.write(struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))


def main():
    select(make_layer((-1.7, -0.1, -2.6), (1.7, 3.3, 3.2), VOX))
    body()
    head()
    legs()
    for c, d, r in (((0.62, 1.55, -0.25), (1, 0.1, 0.1), 0.17), ((0.6, 1.3, 0.15), (1, -0.2, 0.3), 0.14),
                    ((0.66, 1.7, 0.2), (1, 0.3, -0.2), 0.12), ((-0.78, 1.5, -0.9), (-1, 0.2, 0.1), 0.15)):
        trapped(c, d, r)
    taken()        # i tubi; i gomiti e le giunture finiscono nel campo
    verts, faces = surface_nets(F)
    v, c = paint(verts, faces)
    meshes = {"corpo": (v, faces, c)}
    for name, p in parts.items():
        meshes[name] = (np.concatenate(p[0]), np.concatenate(p[1]), np.concatenate(p[2]))
    write_glb(OUT, meshes)
    print("scritto", OUT, {k: len(m[1]) for k, m in meshes.items()}, "totale", sum(len(m[1]) for m in meshes.values()))


main()
