"""LA GRONDAIA VIVA, il Gargoyle colossale (Atto III): un volto di doccione consumato su un cornicione, e otto braccia di
tubi di piombo e lamiera che scendono a terra con le bocche di scarico. Pietra scolpita da un campo di distanza (forme
che si fondono, si scavano, si incrinano), tubi a sezioni con le fascette, getti d'acqua. Colori per vertice con le ombre nelle
pieghe gia' calcolate. Scrive godot/assets/models/gargoyle_scolpito.glb (si apre anche in Blender).
Uso: python tools/gargoyle_scultura.py [--bozza]
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np
from scipy.ndimage import map_coordinates

LOW = "--low" in sys.argv
POLI = float(next((a.split("=")[1] for a in sys.argv if a.startswith("--poli=")), "1.0"))      # piu' alto = piu' poligoni
OUT = Path(__file__).resolve().parents[1] / "godot" / "assets" / "boss" / ("gargoyle_lowpoly.glb" if LOW else "gargoyle_scolpito.glb")
VOX = 0.12 / POLI if LOW else (0.02 if "--bozza" in sys.argv else 0.0125)
THIN_R = 0.058          # sotto questo raggio (dita, ossa, spuntoni) il corpo low poly usa tubi a pochi lati invece del campo
LO = np.array([-1.05, -0.06, -1.15])
HI = np.array([1.05, 1.95, 1.15])
rng = np.random.default_rng(7)


def V(*a):
    return np.array(a, dtype=float)


# ------------------------------------------------------------------ il campo (a strati: corpo, testa, facce)
class Layer:
    pass


def make_layer(lo, hi, vox, thin=False, min_r=0.0):
    L = Layer()
    L.LO, L.HI, L.VOX, L.thin, L.min_r = np.array(lo, dtype=float), np.array(hi, dtype=float), vox, thin, min_r
    L.N = np.ceil((L.HI - L.LO) / vox).astype(int) + 1
    L.AX = [L.LO[i] + np.arange(L.N[i]) * vox for i in range(3)]
    L.F = np.full(L.N, 1.0, dtype=np.float32)
    L.PALE = np.zeros(L.N, dtype=np.float32)
    return L


def select(L):
    global LO, HI, VOX, N, AX, F, PALE, THIN, MIN_R
    LO, HI, VOX, N, AX, F, PALE, THIN, MIN_R = L.LO, L.HI, L.VOX, L.N, L.AX, L.F, L.PALE, L.thin, L.min_r


select(make_layer((-1.05, -0.06, -1.15), (1.05, 1.95, 1.15), VOX, thin=LOW))


def _box(lo, hi, pad):
    sl = []
    for i in range(3):
        a = max(0, int((lo[i] - pad - LO[i]) / VOX))
        b = min(N[i], int((hi[i] + pad - LO[i]) / VOX) + 2)
        sl.append(slice(a, max(a, b)))
    return tuple(sl)


def _grid(sl):
    return np.meshgrid(AX[0][sl[0]], AX[1][sl[1]], AX[2][sl[2]], indexing="ij", sparse=True)


def _smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b + (a - b) * h - k * h * (1.0 - h)


def _put(sl, d, k, sub, pale):
    if any(s.start >= s.stop for s in sl):
        return
    cur = F[sl]
    if sub:
        F[sl] = -_smin(-cur, d, k)
    else:
        F[sl] = _smin(cur, d, k)
    if pale:
        PALE[sl] = np.maximum(PALE[sl], np.clip(1.0 - d / 0.02, 0.0, 1.0) * pale)


def cone(a, b, ra, rb, k=0.04, sub=False, pale=0.0):
    a, b = V(*a), V(*b)
    if THIN and not sub and max(ra, rb) < THIN_R:
        tube("pietra_fine", [a, b], [max(ra, 0.012), max(rb, 0.008)], STONE_FINE, 5, 1, jit=0.0)
        return
    if not sub:
        ra, rb = max(ra, MIN_R), max(rb, MIN_R * 0.8)
    r = max(ra, rb)
    sl = _box(np.minimum(a, b) - r, np.maximum(a, b) + r, k + 0.03)
    x, y, z = _grid(sl)
    ab = b - a
    L2 = float(ab @ ab) or 1e-9
    t = np.clip(((x - a[0]) * ab[0] + (y - a[1]) * ab[1] + (z - a[2]) * ab[2]) / L2, 0.0, 1.0)
    d = np.sqrt((x - a[0] - t * ab[0]) ** 2 + (y - a[1] - t * ab[1]) ** 2 + (z - a[2] - t * ab[2]) ** 2) - (ra + (rb - ra) * t)
    _put(sl, d.astype(np.float32), k, sub, pale)


def chain(pts, radii, k=0.04, sub=False, pale=0.0):
    for i in range(len(pts) - 1):
        cone(pts[i], pts[i + 1], radii[i], radii[i + 1], k, sub, pale)


def egg(c, r, k=0.04, sub=False, pale=0.0, rot=None):
    c, r = V(*c), V(*r)
    R = np.eye(3) if rot is None else rot
    m = float(r.max())
    sl = _box(c - m, c + m, k + 0.03)
    x, y, z = _grid(sl)
    px, py, pz = x - c[0], y - c[1], z - c[2]
    qx = R[0, 0] * px + R[1, 0] * py + R[2, 0] * pz
    qy = R[0, 1] * px + R[1, 1] * py + R[2, 1] * pz
    qz = R[0, 2] * px + R[1, 2] * py + R[2, 2] * pz
    k0 = np.sqrt((qx / r[0]) ** 2 + (qy / r[1]) ** 2 + (qz / r[2]) ** 2)
    k1 = np.sqrt((qx / r[0] ** 2) ** 2 + (qy / r[1] ** 2) ** 2 + (qz / r[2] ** 2) ** 2) + 1e-9
    _put(sl, (k0 * (k0 - 1.0) / k1).astype(np.float32), k, sub, pale)


def block(c, half, rnd=0.03, k=0.03, sub=False, pale=0.0, rot_=None):
    c, half = V(*c), V(*half)
    R = np.eye(3) if rot_ is None else rot_
    m = float(np.linalg.norm(half))
    sl = _box(c - m, c + m, k + 0.03)
    x, y, z = _grid(sl)
    px, py, pz = x - c[0], y - c[1], z - c[2]
    q = [R[0, i] * px + R[1, i] * py + R[2, i] * pz for i in range(3)]
    qx, qy, qz = (np.abs(q[i]) - (half[i] - rnd) for i in range(3))
    out = np.sqrt(np.maximum(qx, 0) ** 2 + np.maximum(qy, 0) ** 2 + np.maximum(qz, 0) ** 2)
    d = out + np.minimum(np.maximum(qx, np.maximum(qy, qz)), 0.0) - rnd
    _put(sl, d.astype(np.float32), k, sub, pale)


def rot(yaw=0.0, pitch=0.0, roll=0.0):
    cy, sy, cp, sp, cr, sr = np.cos(yaw), np.sin(yaw), np.cos(pitch), np.sin(pitch), np.cos(roll), np.sin(roll)
    Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    X = np.array([[1, 0, 0], [0, cp, -sp], [0, sp, cp]])
    Z = np.array([[cr, -sr, 0], [sr, cr, 0], [0, 0, 1]])
    return Y @ X @ Z


def mix(a, b, t):
    return V(*a) + (V(*b) - V(*a)) * t


# ------------------------------------------------------------------ i pezzi a parte (denti, corna, ali, acqua)
parts = {}


SUF = ""        # suffisso dei pezzi mobili: _t = testa, _<tubo>_<tratto> = tubi, _<tubo>_w = acqua
PERNI = {}      # i perni dei tratti e le punte, per l'animazione in Godot


def add_mesh(name, verts, faces, cols):
    if name == "acqua":        # l'acqua e' fatta in gioco: rivoli verticali (gargoyle_anteprima.gd)
        return
    name = name + SUF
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


def tube(name, pts, radii, col, sides=9, n=14, rings=0.0, jit=0.06, tip=None, fixed=False):
    if LOW:
        small = max(radii) < 0.03
        sides = 4 if small else min(sides, 5 if sides < 8 else 6)
        n = n if (n <= 1 or fixed) else (2 if small else max(3, n // 4))
        jit = 0.0
    path = spline(pts, n)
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
        r = np.interp(t, np.linspace(0, 1, len(radii)), radii) * (1.0 + rings * (0.5 if i % 2 else -0.5))
        shade = V(*col) if tip is None else mix(col, tip, t)
        for j in range(sides):
            a = 2 * np.pi * j / sides
            rr = r * (1.0 + rng.uniform(-jit, jit))
            verts.append(c + normal * np.cos(a) * rr + side * np.sin(a) * rr)
            cols.append(np.append(shade * rng.uniform(0.9, 1.1), 1.0))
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


# ------------------------------------------------------------------ colori (sRGB; diventano lineari nel file)
STONE = (0.27, 0.27, 0.30)
STONE_FINE = (0.27, 0.27, 0.30)
BONE = (0.70, 0.66, 0.55)
HORN = (0.17, 0.15, 0.16)
CLAW = (0.12, 0.10, 0.11)


# ------------------------------------------------------------------ colori dei tubi
LEAD = (0.26, 0.29, 0.35)
RUST = (0.31, 0.19, 0.12)
STEEL = (0.14, 0.14, 0.16)
MOUTH = (0.015, 0.015, 0.02)


# ------------------------------------------------------------------ il cornicione e il busto
def slab():
    block((0, 0.80, 0.02), (1.20, 0.21, 0.66), 0.05, 0.04)
    block((0, 1.03, 0.08), (1.28, 0.055, 0.72), 0.03, 0.03)                   # la modanatura in alto
    for i in range(13):                                                        # i dentelli sotto il bordo
        x = -1.08 + i * 0.18
        block((x, 0.54, 0.66), (0.065, 0.075, 0.09), 0.02, 0.02)
    for sx in (-1, 1):                                                         # due mensole che lo reggono
        block((sx * 0.74, 0.40, 0.05), (0.27, 0.25, 0.42), 0.04, 0.04)
        block((sx * 0.74, 0.12, 0.05), (0.19, 0.17, 0.30), 0.04, 0.04)
    block((1.15, 0.78, 0.60), (0.16, 0.12, 0.12), 0.03, 0.03, sub=True)       # uno spigolo sbrecciato
    block((-0.55, 1.07, 0.55), (0.20, 0.06, 0.12), 0.03, 0.03, sub=True)
    egg((0.2, 0.32, 0.4), (0.22, 0.16, 0.2), 0.03, sub=True)
    for c, h in (((1.0, 0.04, 0.55), (0.2, 0.06, 0.14)), ((-0.9, 0.05, 0.62), (0.14, 0.05, 0.12)), ((0.1, 0.03, 0.85), (0.12, 0.04, 0.1))):
        block(c, h, 0.02, 0.02, rot_=rot(rng.uniform(-0.6, 0.6)))             # frammenti caduti a terra


def bust():
    block((0, 1.30, -0.20), (0.70, 0.50, 0.50), 0.09, 0.04)                    # il busto di pietra grezza, sbozzato a spigoli
    block((0, 1.50, -0.44), (0.52, 0.52, 0.38), 0.08, 0.04)
    for sx in (-1, 1):
        block((sx * 0.62, 1.38, -0.12), (0.20, 0.25, 0.24), 0.05, 0.03)        # le spalle
        # i punti dove i tubi escono dalla pietra: bocchettoni
        block((sx * 0.45, 1.5, -0.55), (0.16, 0.16, 0.13), 0.04, 0.03)
        block((sx * 0.62, 1.15, -0.55), (0.14, 0.14, 0.12), 0.04, 0.03)
        block((sx * 0.50, 0.98, -0.46), (0.13, 0.13, 0.11), 0.04, 0.03)
    block((0, 1.7, -0.6), (0.15, 0.15, 0.13), 0.04, 0.03)


# ------------------------------------------------------------------ il volto: scolpito a grandi facce, squadrato ma non a scatole
HC = V(0.0, 1.66, 0.40)
HR = rot(0.12, 0.2, 0.10)


def H(x, y, z):
    return HC + HR @ V(x, y, z)


def head():
    def blk(x, y, z, hx, hy, hz, rnd, k=0.05, sub=False, pale=0.0, extra=None):
        block(H(x, y, z), (hx, hy, hz), rnd, k, sub, pale, HR if extra is None else HR @ extra)

    blk(0, 1.26 - 1.66, -0.02, 0.48, 0.40, 0.40, 0.12, 0.08)                  # il collo
    blk(0, 0.08, -0.10, 0.48, 0.52, 0.44, 0.16, 0.08)                         # il cranio
    blk(0, -0.04, 0.30, 0.38, 0.46, 0.20, 0.11, 0.06, pale=0.25)              # la piastra del volto
    blk(0, 0.20, 0.48, 0.43, 0.075, 0.12, 0.05, 0.05, pale=0.25, extra=rot(0, 0.28))   # l'unico sopracciglio, a cuneo
    for s in (-1, 1):
        blk(s * 0.30, -0.13, 0.42, 0.14, 0.08, 0.10, 0.05, 0.04, pale=0.25, extra=rot(0, 0, s * 0.3))      # zigomi
        blk(s * 0.53, 0.05, -0.04, 0.07, 0.22, 0.13, 0.05, 0.04)                                           # le volute
        blk(s * 0.35, -0.36, 0.28, 0.14, 0.17, 0.13, 0.05, 0.04, sub=True)                                 # guance scavate
    blk(0, -0.10, 0.50, 0.085, 0.18, 0.10, 0.04, 0.04, pale=0.25)             # il naso
    # le orbite: due vuoti angolari, uno piu' grande e piu' basso dell'altro
    blk(-0.19, 0.09, 0.45, 0.115, 0.09, 0.12, 0.04, 0.03, sub=True)
    blk(0.19, 0.13, 0.45, 0.088, 0.074, 0.11, 0.04, 0.03, sub=True)
    # la bocca e' lo scarico: un buco largo con il labbro inferiore a gronda
    blk(0, -0.32, 0.38, 0.27, 0.17, 0.22, 0.05, 0.03, sub=True)
    blk(0, -0.44, 0.34, 0.22, 0.13, 0.20, 0.05, 0.03, sub=True)
    blk(0, -0.57, 0.46, 0.34, 0.08, 0.17, 0.06, 0.05, pale=0.2)
    blk(0, -0.63, 0.60, 0.20, 0.04, 0.12, 0.03, 0.03)
    # la corona di punte sulla testa, ognuna con la sua bocca
    for a in (-0.78, -0.4, 0.0, 0.4, 0.78):
        base = H(np.sin(a) * 0.40, 0.46 + np.cos(a) * 0.1, -0.12)
        tipv = H(np.sin(a) * 0.74, 0.58 + np.cos(a) * 0.30, -0.28)
        cone(base, tipv, 0.095, 0.065, 0.03)
        cone(tipv - HR @ V(0, 0, 0.02), tipv + HR @ V(np.sin(a) * 0.2, 0.2, 0.0), 0.036, 0.036, 0.01, sub=True)
    # denti grossi e consumati, occhi accesi in fondo alle orbite
    for i, u in enumerate((-0.18, -0.07, 0.05, 0.16)):
        a = H(u, -0.2, 0.52)
        tube("denti", [a, a + HR @ V(0, -0.1 - 0.03 * (i % 2), 0.01)], [0.045, 0.034], (0.62, 0.58, 0.48), 5, 1, jit=0.0)
    for i, u in enumerate((-0.2, -0.04, 0.12)):
        a = H(u, -0.5, 0.52)
        tube("denti", [a, a + HR @ V(0, 0.09, 0.0)], [0.045, 0.03], (0.62, 0.58, 0.48), 5, 1, jit=0.0)
    # occhi: luce malata che esce dalle orbite (sinistro verde-bianco, destro e' una telecamera fusa)
    # un occhio resta nell'orbita, luce malata verde-bianca
    pi = H(-0.19, 0.09, 0.40)
    global SUF
    SUF = "_e0"
    tube("occhi", [pi - HR @ V(0, 0.085, 0), pi, pi + HR @ V(0, 0.085, 0)], [0.001, 0.085, 0.001], (0.7, 1.0, 0.55), 8, 6, jit=0.0)
    SUF = "_t"
    # l'altro e' la telecamera fusa: sta nell'orbita, al posto dell'occhio (il viso si deve leggere)
    po = H(0.19, 0.13, 0.36)
    pc = H(0.20, 0.11, 0.44)
    tube("tubi", [po + HR @ V(0, 0.03, 0), H(0.195, 0.12, 0.40), pc + HR @ V(0, 0.0, 0)], [0.04, 0.035, 0.035], MOUTH, 5, 6, jit=0.0)
    tube("tubi", [pc - HR @ V(0, 0, 0.08), pc + HR @ V(0, 0, 0.08)], [0.095, 0.095], STEEL, 8, 2, jit=0.0)
    tube("tubi", [pc + HR @ V(0, 0, 0.07), pc + HR @ V(0, 0, 0.13)], [0.115, 0.115], RUST, 8, 2, jit=0.0)
    SUF = "_e1"
    tube("occhi", [pc + HR @ V(0, 0, 0.12), pc + HR @ V(0, 0, 0.15)], [0.06, 0.06], (1.0, 0.25, 0.15), 8, 2, jit=0.0)
    SUF = "_t"
    # grondaie e ferro: una grondaia che scende dalla corona nell'orbita, fasce di ferro sul cranio
    tube("tubi", [H(-0.30, 0.62, 0.0), H(-0.42, 0.45, 0.30), H(-0.36, 0.25, 0.50), H(-0.30, 0.12, 0.50)], [0.06, 0.06, 0.05, 0.05], LEAD, 5, 10, jit=0.0)
    tube("tubi", [H(0.40, 0.6, -0.05), H(0.52, 0.35, 0.25), H(0.50, 0.02, 0.45), H(0.42, -0.25, 0.50)], [0.05, 0.05, 0.05, 0.05], RUST, 4, 10, jit=0.0)
    for y in (0.38, -0.08):
        pts = [H(np.sin(t) * 0.52, y + 0.05 * np.cos(t * 2), 0.18 + np.cos(t) * 0.28) for t in np.linspace(-1.5, 1.5, 9)]
        tube("tubi", pts, [0.035] * 9, STEEL, 4, 4, jit=0.0)
    tube("tubi", [H(-0.2, 0.55, 0.3), H(-0.2, 0.3, 0.48)], [0.04, 0.04], STEEL, 4, 2, jit=0.0)
    # un tubo al neon dell'insegna, fuso nella guancia destra
    neon = [H(0.30, -0.28, 0.50), H(0.40, -0.18, 0.52), H(0.34, -0.1, 0.53), H(0.45, 0.0, 0.50)]
    tube("occhi", neon, [0.022] * 4, (0.35, 0.95, 1.0), 5, 6, jit=0.0)
    # gola: un cavo di lampioni futuri esce dalla bocca
    tube("tubi", [H(-0.1, -0.5, 0.45), H(-0.2, -0.75, 0.55), H(-0.1, -1.0, 0.5)], [0.04, 0.04, 0.03], MOUTH, 5, 8, jit=0.0)


def trapped(c, d, r):
    c, d = V(*c), V(*d)
    d /= np.linalg.norm(d)
    R = rot(np.arctan2(d[0], d[2]), -np.arcsin(d[1]), rng.uniform(-0.5, 0.5))

    def P(x, y, z):
        return c + R @ (V(x, y, z) * r)

    block(P(0, 0, 0), (r * 0.8, r * 0.95, r * 0.55), r * 0.35, 0.03, pale=0.25, rot_=R)
    for s in (-1, 1):
        block(P(s * 0.34, 0.12, 0.5), (r * 0.2, r * 0.17, r * 0.3), r * 0.08, 0.01, sub=True, rot_=R)
    block(P(0, -0.46, 0.45), (r * 0.28, r * 0.34, r * 0.4), r * 0.1, 0.012, sub=True, rot_=R)


# ------------------------------------------------------------------ gli otto tubi
PIPES = [
    # [punti], raggio, scarica (acqua dalla bocca), spezzato
    ([(0.45, 1.55, -0.58), (0.80, 2.20, -0.45), (1.35, 2.15, -0.05), (1.52, 1.20, 0.30), (1.45, 0.45, 0.62), (1.30, 0.13, 0.95)], 0.082, 1, False),
    ([(0.62, 1.15, -0.60), (1.10, 1.75, -0.72), (1.75, 1.40, -0.38), (1.88, 0.75, 0.05), (1.78, 0.28, 0.45), (1.70, 0.12, 0.62)], 0.075, 0, False),
    ([(0.50, 0.98, -0.50), (1.15, 0.95, -0.82), (1.88, 0.58, -0.60), (2.05, 0.20, -0.20), (1.98, 0.10, 0.2)], 0.07, 0, False),
    ([(0.0, 1.75, -0.62), (0.35, 2.45, -0.30), (0.92, 2.65, 0.25), (1.18, 2.25, 0.75), (1.12, 1.78, 0.98)], 0.09, 1, False),
    ([(-0.45, 1.55, -0.58), (-0.88, 2.05, -0.52), (-1.40, 1.82, -0.10), (-1.58, 1.00, 0.18), (-1.48, 0.35, 0.50), (-1.38, 0.13, 0.82)], 0.08, 1, False),
    ([(-0.62, 1.15, -0.60), (-1.20, 1.58, -0.80), (-1.82, 1.15, -0.45), (-1.95, 0.55, -0.05), (-1.82, 0.12, 0.30)], 0.075, 0, False),
    ([(-0.50, 0.98, -0.50), (-1.05, 0.88, -0.90), (-1.65, 0.62, -0.95), (-2.08, 0.30, -0.65)], 0.07, 0, True),
    ([(-0.18, 1.82, -0.55), (-0.55, 2.40, -0.40), (-0.95, 2.50, 0.00), (-1.05, 2.05, 0.40), (-0.78, 1.55, 0.60)], 0.085, 1, True),
]


def pipes():
    global SUF
    for pi, (pts, r, spout, broken) in enumerate(PIPES):
        path = spline(pts, 36)
        n = len(path) - 1
        cut = [0, int(n * 0.28), int(n * 0.52), int(n * 0.78), n]
        PERNI[str(pi)] = {"p": [[float(a) for a in path[cut[j]]] for j in range(4)], "tip": [float(a) for a in path[n]], "broken": bool(broken)}
        for j in range(4):
            SUF = f"_{pi}_{j}"
            sub = path[cut[j]:cut[j + 1] + 1]
            sub = sub[::3] if len(sub) > 6 else sub
            sub = list(sub)
            if sub[-1] is not path[cut[j + 1]]:
                sub.append(path[cut[j + 1]])
            base = LEAD if j % 2 == 0 else RUST
            col = tuple(np.array(base) * rng.uniform(0.85, 1.12, 3))
            rr = r * (1.04 if j % 2 else 1.0)
            tube("tubi", sub, [rr] * len(sub), col, 6, len(sub) - 1, jit=0.0, fixed=True)
        for jj, k in enumerate(cut[1:4]):                                        # le fascette
            SUF = f"_{pi}_{jj}"
            d = path[min(k + 1, n)] - path[max(k - 1, 0)]
            d = d / np.linalg.norm(d)
            tube("tubi", [path[k] - d * 0.05, path[k] + d * 0.05], [r * 1.55, r * 1.55], STEEL, 6, 1, jit=0.0, fixed=True)
        # la bocca di scarico: un cono svasato e il buio dentro
        SUF = f"_{pi}_3"
        d = path[n] - path[n - 2]
        d = d / np.linalg.norm(d)
        if not broken:
            tube("tubi", [path[n] - d * 0.02, path[n] + d * 0.17], [r * 1.05, r * 1.75], RUST, 6, 1, jit=0.0, fixed=True)
            tube("tubi", [path[n] + d * 0.168, path[n] + d * 0.175], [r * 1.4, r * 1.4], MOUTH, 6, 1, jit=0.0, fixed=True)
        else:                                                      # spezzato: lamiera strappata e piegata
            for a in range(4):
                ang = a * np.pi / 2 + 0.4
                side = np.cross(d, V(0, 1, 0) if abs(d[1]) < 0.9 else V(1, 0, 0))
                side /= np.linalg.norm(side)
                up = np.cross(d, side)
                o = (side * np.cos(ang) + up * np.sin(ang)) * r
                tube("tubi", [path[n] + o * 0.8, path[n] + o * 1.5 + d * rng.uniform(0.05, 0.13)], [r * 0.5, r * 0.08], RUST, 4, 1, jit=0.0)
            tube("tubi", [path[n] + d * 0.002, path[n] + d * 0.01], [r * 0.82, r * 0.82], MOUTH, 6, 1, jit=0.0, fixed=True)
        SUF = f"_{pi}_w"
        if spout and not broken:
            end = path[n] + d * 0.17
            gnd = V(end[0], 0.01, end[2] + 0.06)
            top = end[1]
            tube("acqua", [end, V(end[0] + d[0] * 0.05, top - (top * 0.45), end[2] + d[2] * 0.05), gnd], [0.03, 0.026, 0.035], (0.45, 0.62, 0.68), 4, 5, jit=0.0, fixed=True)
    SUF = ""


def water():
    p0 = H(0.0, -0.5, 0.60)
    tube("acqua", [p0, p0 + V(0.0, -0.18, 0.28), V(0.0, 0.75, 1.02), V(0.0, 0.03, 1.1)], [0.06, 0.08, 0.07, 0.1], (0.45, 0.62, 0.68), 6, 8, jit=0.0, fixed=True)


# ------------------------------------------------------------------ rumore, superficie, colori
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
    verts = LO + (cells + acc / cnt[:, None]) * VOX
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
    c = ((p - LO) / VOX).T
    return map_coordinates(G, c, order=1, mode="nearest")


def paint(verts, faces):
    fn = np.cross(verts[faces[:, 1]] - verts[faces[:, 0]], verts[faces[:, 2]] - verts[faces[:, 0]])
    nr = np.zeros_like(verts)
    for i in range(3):
        np.add.at(nr, faces[:, i], fn)
    nr /= np.linalg.norm(nr, axis=1, keepdims=True) + 1e-12
    # le ombre nelle pieghe: quanto la superficie si chiude su se stessa
    occ = np.zeros(len(verts))
    for h, w in ((0.02, 12.0), (0.045, 7.0), (0.09, 3.5), (0.16, 1.6)):
        occ += np.clip(h - sample(F, verts + nr * h), 0, None) * w
    ao = np.clip(1.0 - occ * 0.75, 0.18, 1.0)
    pale = sample(PALE, verts)
    n1 = lattice_noise(verts, 5.0, 1)
    n2 = lattice_noise(verts, 17.0, 2)
    n3 = lattice_noise(verts, 55.0, 3)
    col = np.array(STONE) * (0.72 + 0.4 * n1 + 0.22 * (n2 - 0.5) + 0.24 * (n3 - 0.5))[:, None]
    col = col * (1 - pale[:, None]) + np.array((0.46, 0.44, 0.39)) * (0.85 + 0.25 * n2 + 0.1 * n3)[:, None] * pale[:, None]
    # macchie di lichene chiaro e muschio dove si posa l'acqua
    lichen = np.clip((lattice_noise(verts, 9.0, 8) - 0.68) * 8, 0, 1) * np.clip(lattice_noise(verts, 31.0, 9) * 2 - 0.5, 0, 1)
    col = col * (1 - 0.5 * lichen[:, None]) + np.array((0.52, 0.55, 0.44)) * 0.5 * lichen[:, None]
    moss = np.clip(nr[:, 1] * 2.0 - 0.7, 0, 1) * np.clip((lattice_noise(verts, 7.0, 4) - 0.45) * 5, 0, 1) * (1 - pale)
    col = col * (1 - moss[:, None]) + np.array((0.19, 0.25, 0.13)) * (0.7 + 0.6 * n3)[:, None] * moss[:, None]
    # colature scure, verticali
    streak = lattice_noise(verts * np.array((1.0, 0.09, 1.0)), 26.0, 5)
    col *= (1.0 - 0.45 * np.clip((streak - 0.58) * 6, 0, 1) * np.clip(1.0 - np.abs(nr[:, 1]), 0, 1))[:, None]
    # crepe
    for seed, sc, wide, deep in ((11, 4.0, 0.016, 0.65), (12, 10.0, 0.018, 0.4)):
        c = np.abs(lattice_noise(verts + 0.05 * (n2 - 0.5)[:, None], sc, seed) - 0.5)
        col *= (1.0 - deep * np.clip(1.0 - c / wide, 0, 1))[:, None]
    # le cavita' (bocca, orbite) sono buio vero
    hollow = np.clip((0.42 - ao) / 0.2, 0, 1)
    col *= (ao * (1.0 - 0.75 * hollow))[:, None]
    if not LOW:
        verts = verts + nr * ((n2 - 0.5) * 0.009 + (n3 - 0.5) * 0.004)[:, None] * (1 - 0.6 * pale)[:, None]
    return verts, np.concatenate([np.clip(col, 0, 1), np.ones((len(col), 1))], 1)


# ------------------------------------------------------------------ il file
def linear(c):
    out = c.copy()
    out[:, :3] = np.where(c[:, :3] <= 0.04045, c[:, :3] / 12.92, ((c[:, :3] + 0.055) / 1.055) ** 2.4)
    return out


def write_glb(path, meshes):
    blob = bytearray()
    views, accs, gm, nodes = [], [], [], []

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

    mats = []
    for name, (v, f, c) in meshes.items():
        if LOW and name.split("_")[0] in ("pietra", "tubi", "corna", "artigli", "volto", "volto_nero", "denti"):
            # facce vere: ogni triangolo ha i suoi vertici e un solo colore (la media dei tre), e un filo di variazione
            tone = 1.0 + (np.random.default_rng(3).random(len(f)) - 0.5) * 0.16
            c = np.repeat((c[f].mean(axis=1) * np.array([1, 1, 1, 1]) * tone[:, None]).clip(0, 1)[:, None, :], 3, axis=1).reshape(-1, 4)
            v = v[f].reshape(-1, 3)
            f = np.arange(len(v), dtype=np.uint32).reshape(-1, 3)
        v = v.astype(np.float32)
        fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        nr = np.zeros_like(v)
        for i in range(3):
            np.add.at(nr, f[:, i], fn)
        nr /= np.linalg.norm(nr, axis=1, keepdims=True) + 1e-12
        mats.append({"name": name, "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.9}})
        prim = {"attributes": {"POSITION": push(v, 34962, 5126, "VEC3", True), "NORMAL": push(nr.astype(np.float32), 34962, 5126, "VEC3"),
                               "COLOR_0": push(linear(c).astype(np.float32), 34962, 5126, "VEC4")},
                "indices": push(f.astype(np.uint32).reshape(-1), 34963, 5125, "SCALAR"), "material": len(mats) - 1}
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


def extract():
    verts, faces = surface_nets(F)
    print("  strato", len(faces), "triangoli")
    return paint(verts, faces) + (faces,)


def merge(group):
    vs, fs, cs, off = [], [], [], 0
    for v, c, f in group:
        vs.append(v)
        cs.append(c)
        fs.append(f + off)
        off += len(v)
    return np.concatenate(vs), np.concatenate(fs), np.concatenate(cs)


def main():
    stone = []
    body_layer = make_layer((-1.35, -0.1, -1.0), (1.35, 2.2, 1.25), VOX, thin=False, min_r=0.0)
    select(body_layer)
    slab()
    bust()
    stone.append(extract())
    global SUF
    # il volto, a griglia intermedia: grandi facce, ma non scatole
    vh = 0.15 / POLI if LOW else VOX
    select(make_layer(HC + V(-0.85, -0.85, -0.8), HC + V(0.85, 0.85, 0.8), vh, thin=False, min_r=0.03 if LOW else 0.0))
    SUF = "_t"
    head()
    water()
    SUF = ""
    head_stone = extract()
    for c, d, r in (((0.30, 1.30, 0.40), (0.55, -0.1, 1.0), 0.13), ((-0.50, 1.18, 0.28), (-0.75, 0.0, 0.8), 0.10)):
        cc = V(*c)
        select(make_layer(cc - 0.28, cc + 0.28, 0.09 / POLI if LOW else VOX, thin=False, min_r=0.03 if LOW else 0.0))
        trapped(c, d, r)
        stone.append(extract())
    select(body_layer)
    pipes()
    verts, faces, cols = merge(stone)
    meshes = {"pietra": (verts, faces, cols), "pietra_t": merge([head_stone])}
    for name, p in parts.items():
        meshes[name] = (np.concatenate(p[0]), np.concatenate(p[1]), np.concatenate(p[2]))
    write_glb(OUT, meshes)
    PERNI["occhi"] = [[float(a) for a in H(-0.19, 0.09, 0.42)], [float(a) for a in H(0.22, -0.05, 0.67)]]
    PERNI["centro"] = [float(a) for a in HC]
    PERNI["bocca"] = [[float(a) for a in H(x, -0.64, 0.68)] for x in (-0.22, -0.07, 0.08, 0.22)]
    PERNI["collo"] = [float(a) for a in (HC + V(0, -0.35, -0.05))]
    json.dump(PERNI, open(OUT.parent.parent.parent / "data" / "gargoyle_perni.json", "w"))
    print("scritto", OUT, {k: len(v[1]) for k, v in meshes.items()}, "totale", sum(len(v[1]) for v in meshes.values()))


main()
