"""Figure IN PIEDI a cubi per la vista di fianco, con le stesse regole dei modelli dall'alto (topdown_chars.py):
stessi colori, stessa sfumatura sulle forme tonde, stesso cubo grosso. Disegnate a codice (niente AI).

Griglia: x = larghezza (la mano destra e' a x alta), y = altezza (0 = piedi), z = profondita' (0 = davanti).
Uso: python standing_chars.py ../godot/assets/standing [--preview file.png]
Scrive <kind>.png: le fette in profondita' una sotto l'altra (largo W, alto H*D). L'alfa dice il pezzo:
255 corpo, 254 gamba sinistra, 253 gamba destra, 252 braccio con l'arma. Cosi' il gioco muove gambe e braccio.
"""
import math, os, sys
from PIL import Image, ImageDraw

from topdown_chars import C, mul, inside

W, H, D = 16, 22, 14
CX, CZ = 8.0, 7.0
BODY, LEG_L, LEG_R, ARM = 255, 254, 253, 252
WING_L, WING_R = 251, 250
SIDE_NEAR, SIDE_FAR = 249, 248      # ali di profilo: battono su e giu' nel piano dello schermo
BROW = (16, 9, 14, 255)
FANG = (154, 146, 126, 255)


class Vx:
    def __init__(s, wide=W, deep=D):
        s.v = {}
        s.w = wide
        s.d = deep

    def put(s, x, y, z, col, part=BODY):
        x, y, z = int(math.floor(x)), int(math.floor(y)), int(math.floor(z))
        if 0 <= x < s.w and 0 <= y < H and 0 <= z < s.d:
            s.v[(x, y, z)] = (col[0], col[1], col[2], part)

    def ell(s, c, r, col, part=BODY, shade=True):
        """ellissoide, con la luce da sopra-davanti e il bordo piu' scuro, come le forme dall'alto"""
        for x in range(s.w):
            for y in range(H):
                for z in range(s.d):
                    n = ((x + .5 - c[0]) / r[0], (y + .5 - c[1]) / r[1], (z + .5 - c[2]) / r[2])
                    d2 = n[0] ** 2 + n[1] ** 2 + n[2] ** 2
                    if d2 <= 1.0:
                        f = 1.0
                        if shade:
                            f = 1.02 + 0.24 * (n[1] * .75 - n[2] * .45 - n[0] * .12) - 0.12 * d2
                        s.put(x, y, z, mul(col, f), part)

    def box(s, x, y, z, w, h, d, col, part=BODY):
        for i in range(int(w)):
            for j in range(int(h)):
                for k in range(int(d)):
                    s.put(x + i, y + j, z + k, col, part)

    def line(s, a, b, col, part=BODY, w=1):
        n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1]), abs(b[2] - a[2])) * 2) + 1
        for i in range(n + 1):
            t = i / n
            p = [a[k] + (b[k] - a[k]) * t for k in range(3)]
            s.box(p[0], p[1], p[2], w, 1, w, col, part)

    def face(s, x, y, col, depth_from=0):
        """dipinge il primo cubo che si incontra guardando da davanti (occhi, bocche)"""
        for z in range(depth_from, D):
            if (x, y, z) in s.v:
                part = s.v[(x, y, z)][3]
                s.v[(x, y, z)] = (col[0], col[1], col[2], part)
                return z
        return -1


def legs(v, col, boot, top=6, spread=2.0, thick=2):
    for part, sx in ((LEG_L, -spread), (LEG_R, spread)):
        x = CX + sx - thick / 2
        v.box(x, 1, CZ - 1, thick, top - 1, thick, col, part)
        v.box(x, 0, CZ - 2, thick, 2, thick + 1, boot, part)


def hood(v, cy, col, eye, r=(3.9, 3.6, 3.8)):
    """il cappuccio col buio dentro e i due occhi accesi: il volto dei modelli dall'alto"""
    v.ell((CX, cy, CZ), r, col)
    v.ell((CX, cy + 2.8, CZ + 1.6), (2.0, 2.2, 2.0), mul(col, 0.9))
    dark = C('#06040a')
    for x in range(int(CX) - 2, int(CX) + 2):
        for y in range(int(cy) - 2, int(cy) + 1):
            z = v.face(x, y, dark)
    for x in (int(CX) - 2, int(CX) + 1):
        v.face(x, int(cy) - 1, eye)


def robe(v, hem, cloth, y0=3, y1=11):
    """tunica a campana"""
    for y in range(y0, y1):
        t = (y - y0) / max(1, y1 - y0 - 1)
        rx = 4.6 - 1.4 * t
        rz = 3.6 - 1.0 * t
        col = hem if y < y0 + 2 else cloth
        for x in range(v.w):
            for z in range(D):
                nx, nz = (x + .5 - CX) / rx, (z + .5 - CZ) / rz
                if nx * nx + nz * nz <= 1.0:
                    v.put(x, y, z, mul(col, 1.02 + 0.2 * (t - 0.5) - 0.1 * nz - 0.08 * (nx * nx + nz * nz)))


def cape(v, col, top=11, bottom=2):
    for y in range(bottom, top):
        back = CZ + 2.4 + (top - y) * 0.32
        half = 2.6 + (top - y) * 0.2
        for x in range(int(CX - half), int(CX + half + 0.5)):
            v.put(x, y, back, mul(col, 0.8 + 0.3 * (y - bottom) / (top - bottom)))
            v.put(x, y, back + 1, mul(col, 0.65 + 0.25 * (y - bottom) / (top - bottom)))


def pauldrons(v, y, col, dx=4.2, r=(2.0, 1.8, 2.4)):
    for sx in (-dx, dx):
        v.ell((CX + sx, y, CZ), r, col)


def arm(v, sx, y, hand, sleeve, part=ARM, reach=3):
    """un braccio piegato in avanti, con la mano"""
    x = CX + sx - (1 if sx > 0 else 0)
    v.line((x, y, CZ), (x, y - 2, CZ - 1), sleeve, part, 1)
    v.line((x, y - 2, CZ - 1), (x, y - 2, CZ - reach), sleeve, part, 1)
    v.put(x, y - 2, CZ - reach - 1, hand, part)
    return (x, y - 2, CZ - reach - 1)


# ------------------------------------------------------------------ eroi
def hero():
    v = Vx()
    legs(v, C('#2a2430'), C('#2a2430'))
    cape(v, C('#7a2e38'))
    robe(v, C('#7a2e38'), C('#2c2438'), 4, 11)
    v.box(CX - 3, 7, CZ - 3, 6, 1, 6, C('#c0a040'))
    pauldrons(v, 10.5, C('#9a9aa6'))
    v.ell((CX, 11, CZ - 1.6), (2.0, 2.2, 1.6), C('#5a525a'))
    hood(v, 14.2, C('#6e666e'), C('#ffc060'))
    hx, hy, hz = arm(v, 5.0, 10, C('#c8a080'), C('#9a9aa6'))
    blade = C('#b0b0ba')
    v.line((hx, hy + 1, hz), (hx, hy + 11, hz - 1), blade, ARM, 1)
    v.put(hx, hy + 12, hz - 1, mul(blade, 1.25), ARM)
    v.box(hx, hy, hz - 1, 1, 1, 4, C('#c0a040'), ARM)
    v.box(hx - 1, hy, hz, 3, 1, 1, C('#c0a040'), ARM)
    arm(v, -5.0, 10, C('#c8a080'), C('#9a9aa6'), BODY, 2)
    return v


def necro():
    v = Vx()
    legs(v, C('#1c1626'), C('#17121f'), 5)
    cape(v, C('#33204e'))
    robe(v, C('#2a1c40'), C('#3a2656'), 2, 11)
    v.box(CX - 3, 7, CZ - 3, 6, 1, 6, C('#5a4a6a'))
    pauldrons(v, 10.4, C('#4a3068'), 3.9, (1.8, 1.6, 2.2))
    v.box(CX - 1, 9, CZ - 4, 2, 2, 1, C('#4e4a56'))
    hood(v, 14.0, C('#55505e'), C('#60f0a0'))
    hx, hy, hz = arm(v, 5.2, 10, C('#8a8a80'), C('#3a2656'))
    wood = C('#4a3624')
    v.line((hx, 1, hz), (hx, 16, hz), wood, ARM, 1)
    v.ell((hx + .5, 18.2, hz + .5), (1.9, 1.9, 1.9), C('#d8d2bc'), ARM)
    for dx in (-1, 1):
        v.face(hx + dx, 18, C('#60f0a0'))
    arm(v, -5.0, 10, C('#8a8a80'), C('#3a2656'), BODY, 2)
    return v


# ------------------------------------------------------------------ mostri
def zombie():
    v = Vx()
    sk = C('#7c8a6c')
    legs(v, C('#2e3036'), C('#232428'), 6, 1.8)
    v.ell((CX, 8.4, CZ), (3.6, 3.4, 2.8), C('#4a4e56'))
    v.ell((CX + 1.2, 8.0, CZ - 2.0), (1.4, 1.8, 1.2), mul(sk, 0.85))      # lo strappo
    hood_y = 13.8
    v.ell((CX, hood_y, CZ - 1.0), (3.4, 3.1, 3.2), sk)
    v.face(int(CX) - 2, 14, C('#e0f080'))
    v.face(int(CX) + 1, 14, C('#101010'))
    for x in range(int(CX) - 2, int(CX) + 2):
        v.face(x, 12, C('#301818'))
    for sx, part in ((-4.4, BODY), (3.4, ARM)):                            # le braccia tese
        x = CX + sx
        v.box(x, 9, CZ - 7, 1, 2, 7, sk, part)
        v.box(x, 9, CZ - 7, 1, 2, 1, mul(sk, 1.18), part)
    return v


def skeleton(archer=False):
    v = Vx()
    bone = C('#c0bca6')
    legs(v, mul(bone, 0.85), mul(bone, 0.7), 7, 1.8, 1)
    v.ell((CX, 6.8, CZ), (2.4, 1.2, 1.8), mul(bone, 0.78))                 # bacino
    v.box(CX - 1, 7, CZ, 2, 5, 1, mul(bone, 0.65))                         # schiena
    for y in (8, 10):
        v.ell((CX, y + 0.5, CZ), (3.0, 0.6, 2.2), bone, BODY, False)       # costole
    v.ell((CX, 11.8, CZ), (3.4, 0.8, 2.0), mul(bone, 0.92))
    v.ell((CX, 15.0, CZ), (3.4, 3.1, 3.2), mul(bone, 1.08))                # teschio
    black = C('#0a0608')
    for x in (int(CX) - 2, int(CX) + 1):
        v.face(x, 15, black)
        v.face(x, 14, black)
    v.face(int(CX) - 2, 15, C('#ff8070'))
    for x in range(int(CX) - 2, int(CX) + 2):
        v.face(x, 13, C('#e8e4d0') if x % 2 == 0 else black)
    hx, hy, hz = arm(v, 4.6, 11, bone, mul(bone, 0.85))
    if archer:
        wood = C('#7a6a52')
        for i in range(-6, 7):
            bend = round((i / 6.0) ** 2 * 3)
            v.put(hx, hy + i, hz - 1 + bend, wood, ARM)
        v.line((hx, hy - 5, hz + 2), (hx, hy + 5, hz + 2), C('#d8d0b8'), ARM, 1)
        v.box(CX + 1, 8, CZ + 2, 2, 5, 2, C('#7a2c2c'))                     # faretra
        arm(v, -4.6, 11, bone, mul(bone, 0.85), BODY, 3)
    else:
        blade = C('#a8a8ae')
        v.line((hx, hy + 1, hz), (hx, hy + 9, hz - 2), blade, ARM, 1)
        v.box(hx - 1, hy, hz, 3, 1, 1, C('#6a5a3a'), ARM)
        arm(v, -4.6, 11, bone, mul(bone, 0.85), BODY, 2)
        v.ell((CX - 5.4, 8.8, CZ - 3.0), (1.0, 3.2, 3.0), C('#b0a070'))     # scudo
        v.put(CX - 7, 8, CZ - 3, C('#8a7a50'))
    return v


def ghoul():
    v = Vx()
    sk = C('#8c8c90')
    legs(v, mul(sk, 0.72), mul(sk, 0.6), 5, 2.4)
    v.ell((CX, 7.6, CZ + 0.6), (4.4, 3.8, 3.6), mul(sk, 0.82))             # gobbo
    v.ell((CX, 11.4, CZ - 2.2), (3.2, 2.8, 3.0), sk)                       # testa in avanti
    for x in (int(CX) - 2, int(CX) + 1):
        v.face(x, 12, C('#ffe070'))
    for x in range(int(CX) - 2, int(CX) + 2):
        v.face(x, 10, C('#e8e4d6') if x % 2 == 0 else C('#080808'))
    for sx, part in ((-4.8, BODY), (4.0, ARM)):                            # braccia lunghe con gli artigli
        x = CX + sx
        v.line((x, 9, CZ), (x, 4, CZ - 3), mul(sk, 0.92), part, 1)
        v.line((x, 4, CZ - 3), (x, 3, CZ - 5), mul(sk, 0.92), part, 1)
        for k in range(3):
            v.put(x, 2 + k, CZ - 6, C('#dcd8c8'), part)
    return v


# ------------------------------------------------------------------ gli altri eroi, e Kilgore quando perde il mantello
def hunter():
    v = Vx()
    legs(v, C('#2e2e34'), C('#2a2420'))
    robe(v, C('#2e2e34'), C('#3c3c40'), 4, 11)
    v.box(CX - 3, 7, CZ - 3, 6, 1, 6, C('#5a4a3a'))
    pauldrons(v, 10.5, C('#5a4a3c'), 3.9, (1.8, 1.6, 2.2))
    hood(v, 14.0, C('#585860'), C('#ffd070'))
    v.box(CX + 1, 8, CZ + 3, 2, 6, 2, C('#5a4a3a'))
    for k in range(2):
        v.put(CX + 1 + k, 14, CZ + 3, C('#d8d0b0'))
    bow_hand(v, C('#7a5a38'), C('#c8a080'), C('#3c3c40'))
    arm(v, -4.8, 10, C('#c8a080'), C('#3c3c40'), BODY, 3)
    return v


def cleric():
    v = Vx()
    legs(v, C('#4a3a2a'), C('#3a2a1c'), 5)
    robe(v, C('#c0a040'), C('#d8d0b8'), 2, 11)
    v.box(CX - 1, 3, CZ - 4, 2, 8, 1, C('#c0a040'))
    pauldrons(v, 10.4, C('#b09a50'), 3.9, (1.8, 1.6, 2.2))
    hood(v, 14.0, C('#c8c0a8'), C('#ffe090'))
    hx, hy, hz = arm(v, 5.0, 10, C('#c8a080'), C('#d8d0b8'))
    v.line((hx, 2, hz), (hx, 16, hz), C('#8a6a3a'), ARM, 1)
    v.box(hx, 16, hz, 1, 5, 1, C('#e8c858'), ARM)
    v.box(hx - 2, 18, hz, 5, 1, 1, C('#e8c858'), ARM)
    arm(v, -5.0, 10, C('#c8a080'), C('#d8d0b8'), BODY, 2)
    return v


def kilgore_bare():
    """senza mantello ne' cappuccio: la camicia rattoppata, i capelli, la barba"""
    v = Vx()
    skin, shirt, hair = C('#d0a888'), C('#d8d2c0'), C('#5a3a24')
    legs(v, C('#4a4450'), C('#2a2430'), 6)
    v.ell((CX, 8.4, CZ), (3.2, 3.4, 2.4), shirt)
    v.box(CX - 3, 6, CZ - 2, 6, 1, 4, C('#6a4a2a'))
    for x, y in ((6, 9), (9, 8)):
        v.face(x, y, C('#a84848'))
    v.ell((CX, 14.0, CZ), (3.3, 3.2, 3.2), skin)
    v.ell((CX, 16.0, CZ + 0.6), (3.6, 2.0, 3.4), hair)
    v.ell((CX, 14.4, CZ + 2.0), (3.4, 2.8, 2.0), hair)
    for x in (int(CX) - 2, int(CX) + 1):
        v.face(x, 14, C('#201818'))
    for x in range(int(CX) - 2, int(CX) + 2):
        v.face(x, 12, mul(hair, 1.1))
        v.face(x, 11, hair)
    arm(v, 4.6, 10, skin, shirt)
    arm(v, -4.6, 10, skin, shirt, BODY, 2)
    return v


# ------------------------------------------------------------------ pezzi comuni
def eyes2(v, y, col, dx=1):
    for x in (int(v.w / 2) - 1 - dx, int(v.w / 2) + dx):
        v.face(x, int(y), col)


def mouth(v, y, col, teeth=None):
    for x in range(int(v.w / 2) - 2, int(v.w / 2) + 2):
        v.face(x, int(y), teeth if teeth and x % 2 == 0 else col)


def bow_hand(v, wood, hand, sleeve, sx=4.8, y=10):
    hx, hy, hz = arm(v, sx, y, hand, sleeve)
    for i in range(-6, 7):
        v.put(hx, hy + i, hz - 1 + round((i / 6.0) ** 2 * 3), wood, ARM)
    v.line((hx, hy - 5, hz + 2), (hx, hy + 5, hz + 2), C('#d8d0b8'), ARM, 1)


def pole(v, hx, hz, y0, y1, col):
    v.line((hx, y0, hz), (hx, y1, hz), col, ARM, 1)


def blade_up(v, hx, hy, hz, n, col, hilt):
    v.line((hx, hy + 1, hz), (hx, hy + n, hz - 2), col, ARM, 1)
    v.box(hx - 1, hy, hz, 3, 1, 1, hilt, ARM)


def axe(v, hx, hz, top, wood, steel):
    pole(v, hx, hz, top - 12, top, wood)
    v.box(hx, top - 3, hz - 3, 1, 4, 3, steel, ARM)
    v.box(hx, top - 4, hz - 3, 1, 1, 2, mul(steel, 0.8), ARM)


def wings(v, y, span, col, bone, z=None):
    """due ali ai lati, pezzi a parte per sbatterle: larghe, col bordo smerlato e l'osso sopra"""
    z = CZ + 1.0 if z is None else z
    mid = v.w / 2
    for part, sx in ((WING_L, -1), (WING_R, 1)):
        for i in range(2, int(span) + 1):
            t = i / span
            x = mid + sx * i - (1 if sx < 0 else 0)
            top = y + 2.0 + 2.2 * math.sin(t * 2.4) - t * 1.2
            low = y - 2.4 + (1.6 if i % 3 == 0 else 0.0) + t * 1.4
            for yy in range(int(round(low)), int(round(top)) + 1):
                v.put(x, yy, z, mul(col, 1.1 - 0.3 * t), part)
            v.put(x, int(round(top)) + 1, z, bone, part)


def centred(fn):
    """le figure larghe disegnano attorno al proprio centro"""
    def run(*a, **k):
        global CX
        keep = CX
        try:
            return fn(*a, **k)
        finally:
            CX = keep
    return run


def wide_canvas(width):
    global CX
    CX = width / 2.0
    return Vx(width)


# ------------------------------------------------------------------ piccoli, bestie, volanti
@centred
def imp():
    v = wide_canvas(26)
    sk = C('#a8382e')
    legs(v, mul(sk, 0.75), C('#3a1a20'), 5, 1.8)
    v.ell((CX, 7.6, CZ), (3.0, 3.0, 2.6), mul(sk, 0.88))
    v.ell((CX, 12.8, CZ - 1.0), (3.4, 3.0, 3.2), sk)
    for sx in (-3, 2):
        v.line((CX + sx, 15, CZ - 1), (CX + sx * 1.6, 19, CZ), C('#d8d0b0'), BODY, 1)
    eyes2(v, 13, C('#ffe060'))
    mouth(v, 11, C('#200808'), C('#e8e0c8'))
    arm(v, 3.8, 9, C('#d8d0b0'), sk)
    arm(v, -3.8, 9, C('#d8d0b0'), sk, BODY, 3)
    v.line((CX, 6, CZ + 2), (CX, 2, CZ + 6), mul(sk, 0.8), BODY, 1)
    v.put(CX, 1, CZ + 6, C('#c05048'))
    wings(v, 10.0, 12.0, C('#6a2832'), C('#3a1a20'))
    return v


@centred
def bat():
    v = wide_canvas(26)
    bd = C('#5a5068')
    v.ell((CX, 8.0, CZ), (2.6, 3.2, 2.4), bd)
    v.ell((CX, 12.0, CZ - 1.0), (2.6, 2.4, 2.4), mul(bd, 1.15))
    for sx in (-2, 1):
        v.box(CX + sx, 14, CZ - 1, 1, 2, 1, mul(bd, 0.8))
    eyes2(v, 12, C('#ff5878'))
    mouth(v, 11, C('#180810'), C('#e8e0e8'))
    wings(v, 9.0, 12.0, C('#6a5c80'), C('#2e2840'))
    return v


@centred
def crow():
    """il corvo con la bisaccia: chi lo abbatte si tiene quello che porta"""
    v = wide_canvas(24)
    f = C('#343846')
    v.ell((CX, 11.0, CZ + 0.5), (2.4, 2.6, 3.6), f)
    v.ell((CX, 14.0, CZ - 2.6), (2.0, 2.0, 2.0), mul(f, 1.3))
    v.box(CX - 1, 13, CZ - 6, 2, 1, 2, C('#c8a850'))
    eyes2(v, 14, C('#e8e8f0'), 0)
    v.box(CX - 2, 10, CZ + 4, 4, 1, 3, mul(f, 0.85))
    v.ell((CX, 6.0, CZ), (2.8, 2.8, 2.8), C('#b09050'))
    v.box(CX - 1, 8, CZ, 2, 2, 1, C('#6a4a2a'))
    v.face(int(CX) - 1, 6, C('#ffe070'))
    wings(v, 11.5, 11.0, mul(f, 1.2), C('#14161c'))
    return v


@centred
def harpy():
    v = wide_canvas(26)
    for part, sx in ((LEG_L, -1.6), (LEG_R, 1.6)):
        v.box(CX + sx - 0.5, 1, CZ, 1, 5, 1, C('#d0b050'), part)
        v.box(CX + sx - 1, 0, CZ - 1, 2, 1, 3, C('#d0b050'), part)
    v.ell((CX, 8.6, CZ), (2.8, 3.4, 2.6), C('#6a5a50'))
    v.ell((CX, 13.8, CZ), (3.0, 2.8, 2.8), C('#d8d0c8'))
    v.ell((CX, 15.8, CZ + 1.0), (3.4, 2.0, 3.0), C('#3a2a40'))
    eyes2(v, 14, C('#ff7088'))
    mouth(v, 12, C('#6a2030'))
    wings(v, 10.0, 12.0, C('#5a4a5a'), C('#3a2e40'))
    return v


def wisp():
    v = Vx()
    v.ell((CX, 6.0, CZ + 1.5), (1.6, 3.6, 1.6), C('#5a7a98'))
    v.ell((CX, 11.0, CZ), (3.6, 4.4, 3.4), C('#7a9ab8'))
    v.ell((CX, 12.4, CZ - 0.8), (2.4, 2.8, 2.4), C('#b8d8e8'))
    for x in (int(CX) - 2, int(CX) + 1):
        v.face(x, 12, C('#102030'))
        v.face(x, 13, C('#102030'))
    mouth(v, 10, C('#1a3040'))
    return v


def toad():
    v = Vx()
    sk = C('#6a7a50')
    for part, sx in ((LEG_L, -4.6), (LEG_R, 4.6)):
        v.ell((CX + sx, 2.6, CZ + 1.5), (1.8, 2.6, 3.0), mul(sk, 0.8), part)
        v.box(CX + sx - 1, 0, CZ - 2, 2, 1, 4, mul(sk, 0.7), part)
    v.ell((CX, 4.4, CZ + 0.8), (4.8, 3.6, 4.2), sk)
    v.ell((CX, 6.0, CZ - 2.4), (3.8, 2.8, 3.0), mul(sk, 1.1))
    for sx in (-2.6, 2.6):
        v.ell((CX + sx, 9.0, CZ - 2.6), (1.4, 1.4, 1.4), mul(sk, 1.25))
        v.face(int(CX + sx - 0.4), 9, C('#ffe060'))
    mouth(v, 5, C('#2a2418'))
    for x, y, z in ((6, 7, 8), (9, 6, 10), (8, 8, 7)):
        v.put(x, y, z, mul(sk, 0.65))
    return v


def rat():
    v = Vx()
    fur = C('#7a6e70')
    for part, sx in ((LEG_L, -2.0), (LEG_R, 2.0)):
        for z in (CZ - 2, CZ + 2):
            v.box(CX + sx - 0.5, 0, z, 1, 2, 1, C('#b08888'), part)
    v.ell((CX, 3.8, CZ + 1.0), (2.8, 2.6, 4.2), fur)
    v.ell((CX, 4.4, CZ - 3.6), (2.0, 1.9, 2.6), mul(fur, 1.12))
    for sx in (-2, 1):
        v.box(CX + sx, 6, CZ - 3, 1, 2, 1, C('#c09090'))
    eyes2(v, 5, C('#ff6070'), 0)
    v.line((CX, 3, CZ + 5), (CX, 5, CZ + 6.5), C('#b08888'), BODY, 1)
    return v


def wolf():
    v = Vx()
    fur, dk = C('#80808c'), C('#4a4a56')
    for part, sx in ((LEG_L, -2.0), (LEG_R, 2.0)):
        for z in (CZ - 3, CZ + 3):
            v.box(CX + sx - 1, 0, z, 2, 6, 2, dk, part)
    v.ell((CX, 7.6, CZ + 1.0), (3.0, 3.0, 5.2), fur)
    v.ell((CX, 10.4, CZ - 3.4), (2.6, 2.6, 2.6), mul(fur, 1.1))
    v.box(CX - 1, 9, CZ - 7, 2, 2, 2, mul(fur, 1.25))
    v.box(CX - 1, 10, CZ - 7, 2, 1, 1, C('#14101a'))
    for sx in (-2.5, 1.5):
        v.box(CX + sx, 13, CZ - 3, 1, 2, 1, dk)
    eyes2(v, 11, C('#ffc060'))
    v.line((CX, 8, CZ + 6), (CX, 12, CZ + 6.9), mul(fur, 0.8), BODY, 2)
    for i in range(6):
        v.put(CX - 1 + i % 2, 10, CZ - 1 + i, dk)
    return v


@centred
def spider():
    v = wide_canvas(22)
    sk, legc = C('#4a4658'), C('#2e2a3c')
    for i, z in enumerate((CZ - 4, CZ - 1.5, CZ + 1, CZ + 3.5)):
        for part, sx in ((LEG_L, -1), (LEG_R, 1)):
            knee = (CX + sx * 6.5, 8 + (i % 2), z + (i - 1.5) * 0.8)
            v.line((CX + sx * 2, 4, z), knee, legc, part, 1)
            v.line(knee, (CX + sx * 9.4, 0, z + (i - 1.5) * 1.4), mul(legc, 0.85), part, 1)
    v.ell((CX, 5.4, CZ + 2.0), (3.8, 3.4, 4.2), sk)
    v.ell((CX, 4.6, CZ - 3.2), (2.6, 2.2, 2.4), mul(sk, 1.15))
    for x in range(int(CX) - 2, int(CX) + 2):
        v.face(x, 5, C('#ff5060'))
    v.face(int(CX) - 1, 7, C('#c85060'))
    return v


def ooze():
    v = Vx()
    sl = C('#7a4a50')
    v.ell((CX, 2.6, CZ), (6.4, 4.0, 5.4), sl)
    v.ell((CX - 1.6, 6.0, CZ - 0.5), (3.6, 3.6, 3.4), mul(sl, 1.2))
    v.ell((CX + 2.6, 4.6, CZ + 0.5), (3.0, 2.8, 3.0), mul(sl, 0.9))
    v.face(int(CX) - 3, 7, C('#ffe0e0'))
    v.face(int(CX) - 1, 6, C('#ffa0a0'))
    v.face(int(CX) + 2, 5, C('#ffa0a0'))
    return v


@centred
def gargoyle():
    v = wide_canvas(26)
    st = C('#6a6a74')
    legs(v, mul(st, 0.85), C('#303038'), 6, 2.2, 2)
    v.ell((CX, 8.6, CZ), (4.0, 3.6, 3.2), st)
    v.ell((CX, 13.6, CZ - 1.2), (3.4, 3.0, 3.2), mul(st, 1.1))
    for sx in (-3, 2):
        v.line((CX + sx, 16, CZ - 1), (CX + sx * 1.4, 19, CZ), C('#3a3a42'), BODY, 1)
    eyes2(v, 14, C('#ffb040'))
    mouth(v, 12, C('#141018'), C('#d8d4c8'))
    arm(v, 5.0, 10, C('#d8d4c8'), st)
    arm(v, -5.0, 10, C('#d8d4c8'), st, BODY, 3)
    wings(v, 11.0, 12.0, C('#6a6a58'), C('#44444c'))
    return v


# ------------------------------------------------------------------ umanoidi
def goblin(kind='goblin'):
    v = Vx()
    skin = C('#76905a')
    legs(v, mul(skin, 0.7), C('#3a2a1c'), 5, 1.8)
    v.ell((CX, 7.4, CZ), (3.0, 2.8, 2.4), C('#4a3a2c'))
    v.ell((CX, 12.2, CZ - 0.5), (3.4, 3.0, 3.2), skin)
    for sx in (-1, 1):
        v.line((CX + sx * 3, 13, CZ), (CX + sx * 6.5, 14.5, CZ + 1), skin, BODY, 1)
    eyes2(v, 13, C('#ffe030'))
    mouth(v, 11, C('#0a0806'), C('#e8e4d0'))
    if kind == 'archer':
        bow_hand(v, C('#6a5236'), skin, C('#4a3a2c'), 4.2, 9)
        v.box(CX + 1, 6, CZ + 2, 2, 4, 2, C('#5a4630'))
    else:
        hx, hy, hz = arm(v, 4.2, 9, skin, C('#4a3a2c'))
        if kind == 'shaman':
            pole(v, hx, hz, 1, 15, C('#5a4630'))
            v.ell((hx + .5, 16.6, hz + .5), (1.6, 1.6, 1.6), C('#d8d0b8'), ARM)
            v.face(hx, 17, C('#70f0b0'))
            for i, c in enumerate(('#c04838', '#d8a838', '#c04838', '#2a8a6a', '#d8a838')):
                v.box(CX - 3 + i * 1.3, 15, CZ, 1, 3 + (2 - abs(i - 2)), 1, C(c))
            for x in range(int(CX) - 2, int(CX) + 2):
                v.face(x, 14, C('#e0d8c0'))
        else:
            blade_up(v, hx, hy, hz, 6, C('#b8bcc4'), C('#6a4a2a'))
    arm(v, -4.2, 9, skin, C('#4a3a2c'), BODY, 2)
    return v


def kobold():
    v = Vx()
    sk = C('#8a5a3a')
    legs(v, mul(sk, 0.8), mul(sk, 0.6), 5, 1.6)
    v.ell((CX, 7.2, CZ), (2.6, 2.8, 2.2), C('#6a4a38'))
    v.ell((CX, 11.8, CZ - 0.5), (3.0, 2.8, 2.8), sk)
    v.box(CX - 1, 10, CZ - 5, 2, 2, 3, mul(sk, 1.2))
    for sx in (-3, 2):
        v.line((CX + sx, 14, CZ), (CX + sx * 1.4, 17, CZ + 1), C('#e8e0cc'), BODY, 1)
    eyes2(v, 12, C('#ffd840'))
    v.line((CX, 6, CZ + 2), (CX, 2, CZ + 6), mul(sk, 0.85), BODY, 1)
    hx, hy, hz = arm(v, 4.0, 9, sk, C('#6a4a38'))
    pole(v, hx, hz, 1, 16, C('#6a4a2a'))
    v.box(hx, 17, hz, 1, 2, 1, C('#b8bcc4'), ARM)
    return v


@centred
def orc():
    v = wide_canvas(20)
    sk = C('#6a8250')
    legs(v, C('#3a332c'), C('#2a2622'), 7, 2.4)
    v.ell((CX, 9.4, CZ), (4.6, 3.8, 3.2), C('#4a3a32'))
    v.ell((CX, 10.0, CZ - 2.4), (2.6, 2.0, 1.2), C('#7a7a6a'))
    pauldrons(v, 11.4, sk, 5.0, (2.2, 2.0, 2.6))
    v.ell((CX, 15.4, CZ - 0.6), (3.4, 3.0, 3.2), sk)
    eyes2(v, 16, C('#ffe040'))
    mouth(v, 14, C('#0a0806'), C('#f0ece0'))
    hx, hy, hz = arm(v, 6.2, 11, sk, sk)
    axe(v, hx, hz, 17, C('#5a4630'), C('#9a9aa4'))
    arm(v, -6.2, 11, sk, sk, BODY, 2)
    v.ell((CX - 7.0, 9.0, CZ - 3.0), (1.0, 3.4, 3.0), C('#9a9aa4'))
    return v


@centred
def brute(skin, cloth, weapon):
    """troll e orco gigante: spalle enormi, testa piccola, braccia lunghe (nel gioco sono anche piu' grandi)"""
    v = wide_canvas(22)
    sk = C(skin)
    legs(v, mul(sk, 0.75), mul(sk, 0.6), 6, 2.8, 3)
    v.ell((CX, 9.6, CZ), (5.6, 4.4, 4.0), sk)
    v.box(CX - 5, 6, CZ - 3, 10, 2, 6, C(cloth))
    for sx in (-5.4, 5.4):
        v.ell((CX + sx, 12.0, CZ), (2.6, 2.4, 2.8), mul(sk, 1.05))
    v.ell((CX, 15.4, CZ - 1.8), (3.2, 2.8, 3.0), mul(sk, 1.1))
    eyes2(v, 16, C('#ffe070' if weapon == 'club' else '#704040'))
    mouth(v, 14, C('#2a1810'), C('#ece8d8'))
    x = CX + 7.2
    v.line((x, 11, CZ), (x, 5, CZ - 3), sk, ARM, 2)
    if weapon == 'club':
        v.line((x, 5, CZ - 4), (x, 14, CZ - 6), C('#5a4630'), ARM, 1)
        v.ell((x + .5, 16.0, CZ - 5.8), (1.9, 2.6, 1.9), C('#6a5a46'), ARM)
    else:
        v.ell((x, 4.6, CZ - 3.6), (1.8, 1.8, 1.8), mul(sk, 1.1), ARM)
    v.line((CX - 8.4, 11, CZ), (CX - 8.4, 5, CZ - 3), sk, BODY, 2)
    return v


def lizardman():
    v = Vx()
    sk = C('#5e8a60')
    legs(v, mul(sk, 0.8), mul(sk, 0.65), 6, 2.0)
    v.line((CX, 6, CZ + 2), (CX, 1, CZ + 6), mul(sk, 0.8), BODY, 2)
    v.ell((CX, 8.6, CZ), (3.2, 3.6, 2.6), mul(sk, 0.85))
    for y in range(6, 11, 2):
        for x in range(int(CX) - 1, int(CX) + 1):
            v.face(x, y, C('#a85860'))
    v.ell((CX, 13.8, CZ - 0.8), (2.8, 2.6, 3.0), sk)
    v.box(CX - 1, 12, CZ - 6, 2, 2, 3, mul(sk, 1.1))
    eyes2(v, 15, C('#ffe040'))
    for i in range(4):
        v.put(CX - 1, 16 - i * 2, CZ + 2 + i * 0.4, C('#a85860'))
    hx, hy, hz = arm(v, 4.4, 10, sk, sk)
    pole(v, hx, hz, 1, 17, C('#5a4630'))
    v.box(hx, 18, hz, 1, 3, 1, C('#b0b4c0'), ARM)
    arm(v, -4.4, 10, sk, sk, BODY, 2)
    v.ell((CX - 5.2, 8.6, CZ - 3.0), (1.0, 3.0, 2.8), C('#7a5a38'))
    return v


def robed(cloth, dark, hood_col, eye, weapon='staff', orb='#d8d0e0', glow='#ff80d0', crown=None, doctor=False):
    """negli abiti lunghi: evocatori, cultisti, spettri, medici della peste"""
    v = Vx()
    cl = C(cloth)
    legs(v, C(dark), C(dark), 4)
    cape(v, mul(cl, 0.9))
    robe(v, C(dark), cl, 2, 11)
    pauldrons(v, 10.4, mul(cl, 1.12), 3.9, (1.8, 1.6, 2.2))
    hood(v, 14.0, C(hood_col), C(eye))
    if doctor:
        v.ell((CX, 16.4, CZ), (5.4, 0.6, 5.4), C('#1a1a1a'), BODY, False)
        v.ell((CX, 18.0, CZ), (2.6, 1.8, 2.6), C('#1a1a1a'))
        v.line((CX - 0.5, 13, CZ - 4), (CX - 0.5, 11, CZ - 7), C('#d8d0b8'), BODY, 1)
    if crown:
        for i in range(5):
            v.box(CX - 4 + i * 2, 17 + (1 if i % 2 == 0 else 0), CZ, 1, 2, 1, C(crown))
    hx, hy, hz = arm(v, 5.0, 10, C('#8a8a80'), cl)
    if weapon == 'staff':
        pole(v, hx, hz, 1, 16, C('#5a4630'))
        v.ell((hx + .5, 17.8, hz + .5), (1.8, 1.8, 1.8), C(orb), ARM)
        v.face(hx, 18, C(glow))
    elif weapon == 'dagger':
        blade_up(v, hx, hy, hz, 5, C('#c0c0c8'), C('#6a4a2a'))
    elif weapon == 'scythe':
        pole(v, hx, hz, 1, 20, C('#4a3a2c'))
        for i in range(8):
            v.box(hx, 20 - (i * i) // 14, hz - 1 - i, 1, 2 if i < 5 else 1, 1, C('#e0e4ec'), ARM)
    arm(v, -5.0, 10, C('#8a8a80'), cl, BODY, 2)
    return v


@centred
def knight(armor, cloth, eye, cape_col='#5a1c28', pale=False):
    v = wide_canvas(20)
    ar = C(armor)
    legs(v, mul(ar, 0.7), C('#2a2630'), 6, 2.2)
    cape(v, C(cape_col), 12, 1)
    v.ell((CX, 8.8, CZ), (3.8, 3.8, 3.0), C(cloth))
    v.ell((CX, 9.8, CZ - 2.2), (2.6, 2.4, 1.2), ar)
    pauldrons(v, 11.4, mul(ar, 0.9), 4.6, (2.2, 2.0, 2.6))
    if pale:                                                     # il vampiro: faccia bianca, capelli, colletto alto
        v.ell((CX, 14.8, CZ), (3.0, 3.0, 3.0), C('#d8d0d4'))
        v.ell((CX, 16.8, CZ + 0.8), (3.4, 1.8, 3.2), C('#1a1018'))
        eyes2(v, 15, C('#ff3030'))
        mouth(v, 13, C('#400810'), C('#f0ece0'))
        for sx in (-4, 3):
            v.box(CX + sx, 12, CZ + 1, 1, 6, 2, C(cape_col))
    else:
        hood(v, 15.0, ar, C(eye), (3.6, 3.4, 3.6))
    hx, hy, hz = arm(v, 5.6, 11, C('#8a7a70'), ar)
    blade_up(v, hx, hy, hz, 11, C('#9a9aa8'), C('#7a5a30'))
    arm(v, -5.6, 11, C('#8a7a70'), ar, BODY, 2)
    return v


@centred
def berserker():
    v = wide_canvas(20)
    sk = C('#9a7a70')
    legs(v, C('#4a2e2a'), C('#3a2a2a'), 7, 2.4)
    v.ell((CX, 9.4, CZ), (4.4, 3.8, 3.0), C('#7a3a38'))
    pauldrons(v, 11.4, sk, 4.8, (2.2, 2.0, 2.4))
    v.ell((CX, 15.2, CZ - 0.4), (3.2, 3.0, 3.0), sk)
    v.ell((CX, 17.2, CZ), (3.8, 1.8, 3.6), C('#2a1c1c'))
    eyes2(v, 15, C('#ff5030'))
    mouth(v, 13, C('#1a0808'), C('#d8d0c0'))
    hx, hy, hz = arm(v, 6.0, 11, sk, sk)
    axe(v, hx, hz, 17, C('#6a5a46'), C('#c0c0c8'))
    x2, _, z2 = arm(v, -6.0, 11, sk, sk, BODY, 3)
    v.line((x2, 6, z2), (x2, 14, z2), C('#6a5a46'), BODY, 1)
    v.box(x2, 12, z2 - 2, 1, 3, 2, C('#c0c0c8'))
    return v


@centred
def abomination():
    v = wide_canvas(24)
    fl = C('#8a6e68')
    legs(v, mul(fl, 0.75), mul(fl, 0.6), 4, 3.4, 3)
    v.ell((CX, 8.6, CZ), (7.0, 5.6, 5.0), fl)
    v.ell((CX - 3.6, 13.4, CZ - 1.4), (3.4, 3.0, 3.0), mul(fl, 1.12))
    v.ell((CX + 3.4, 14.0, CZ - 0.6), (2.8, 2.6, 2.6), mul(fl, 0.92))
    for x, y in ((9, 14), (7, 14), (14, 15), (16, 15), (13, 9)):
        v.face(x, y, C('#ffd070'))
    for x in range(8, 16):
        v.face(x, 7, C('#e8d8c8') if x % 2 == 0 else C('#2a1418'))
    for part, sx in ((BODY, -8.8), (ARM, 8.0)):
        v.line((CX + sx, 11, CZ), (CX + sx, 4, CZ - 4), mul(fl, 0.9), part, 2)
        v.box(CX + sx, 2, CZ - 5, 2, 2, 1, C('#d8d0c0'), part)
    return v


MAKERS = {'hunter': hunter, 'cleric': cleric, 'kilgore_bare': kilgore_bare, 'imp': imp, 'bat': bat, 'crow': crow,
          'harpy': harpy, 'wisp': wisp, 'toad': toad, 'rat': rat, 'wolf': wolf, 'spider': spider, 'ooze': ooze,
          'gargoyle': gargoyle, 'goblin': goblin, 'goblin_archer': lambda: goblin('archer'),
          'goblin_shaman': lambda: goblin('shaman'), 'kobold': kobold, 'orc': orc,
          'troll': lambda: brute('#808a68', '#4a4030', 'club'), 'ogre': lambda: brute('#b0a08a', '#6a5a48', 'fist'),
          'lizardman': lizardman,
          'cultist': lambda: robed('#6a4a48', '#301818', '#5a4040', '#ffd060', 'dagger'),
          'summoner': lambda: robed('#3a2850', '#2c2234', '#4a3a5a', '#ff80d0'),
          'wraith': lambda: robed('#4a5a78', '#34445e', '#2a3048', '#a0f0ff', 'scythe'),
          'reaper': lambda: robed('#2a2430', '#1a1620', '#3a3440', '#c0f0ff', 'scythe'),
          'frost_mage': lambda: robed('#2c3a58', '#26344e', '#3a3e50', '#80e8ff', 'staff', '#b8e0ff', '#ffffff', '#c0e8ff'),
          'plague_doc': lambda: robed('#242a24', '#1e241e', '#303030', '#7ad0a0', 'staff', '#4a8a50', '#80f0a0', None, True),
          'knight_fallen': lambda: knight('#6a6a76', '#2e2a3a', '#ff6040'),
          'vampire': lambda: knight('#4a2430', '#1c1420', '#ff3030', '#5a1c28', True),
          'berserker': berserker, 'abomination': abomination,
          'hero': hero, 'necro': necro, 'zombie': zombie, 'skeleton': skeleton,
          'skel_archer': lambda: skeleton(True), 'ghoul': ghoul}


# ------------------------------------------------------------------ CHI VOLA, DI PROFILO
# Disegnati di fianco: davanti = z basse. Tozzi e pieni, a cubi; cupi e gotici. Le ali sono due lastre nel piano del
# profilo, disegnate alzate, con la radice in basso: il gioco le fa girare attorno a quella radice.
PW, PD = 10, 28
PM = PW / 2.0


def both_sides(v, y, z, col):
    """dipinge il cubo piu' esterno su tutti e due i fianchi (occhi, denti, crepe)"""
    y, z = int(y), int(z)
    for xs in (range(v.w), range(v.w - 1, -1, -1)):
        for x in xs:
            if (x, y, z) in v.v:
                part = v.v[(x, y, z)][3]
                v.v[(x, y, z)] = (col[0], col[1], col[2], part)
                break


# Le ali, cubo per cubo (la prima colonna e' davanti, l'ultima riga e' la radice sul dorso).
# B osso, M membrana o piume, m in ombra, H piume in luce, C artiglio, . vuoto
WING_BAT = [
    "..C..............",
    "..BB.............",
    "...BBB...........",
    "...BMBBB.........",
    "...BMMMBBBB......",
    "..BMMMMMMMBBBB...",
    "..BMBMMMMMMMMBBBB",
    "..BMMBMMMMMMm....",
    ".BMMMMBMMmm......",
    ".BMMMMMBBBBBBBB..",
    ".BMMMm.MBmm......",
    "BBMm....mBm......",
    "BBm......mBBB....",
    "BB...............",
]
WING_GARGOYLE = [
    "..C...............",
    "..CBB.............",
    "..BBBBB...........",
    "...BBMBBB.........",
    "...BBMMMBBBBB.....",
    "..BBMMMMMMMMBBBB..",
    "..BBMBMMMMMMMMBBBB",
    "..BBMMBMMMMMMmm..C",
    ".BBMMMMBMMMmm.....",
    ".BBMMMMMBBBBBBBB..",
    ".BBMMMm.MBBmm...C.",
    "BBBMm....mBBm.....",
    "BBBm......mBBBB...",
    "BBB..........C....",
]
WING_CROW = [
    "..HHHHHHH.......",
    ".BHHHHHHHHHHHHHH",
    ".BMMMMMMM.......",
    ".BMMMMMMMMMMMMM.",
    ".BMMMMMMM.......",
    ".BmmmmmmmmmmmH..",
    "BBmmmmmm........",
    "BBmmmmmmmmmH....",
    "BBmm.mm.........",
    "BB...mmmmm......",
    "BB..............",
]
WING_HARPY = [
    "..C..............",
    "..BHHHHHHH.......",
    ".BBHHHHHHHHHHHHHH",
    ".BMMMMMMMM.......",
    ".BMMMMMMMMMMMMMM.",
    ".BMMMMMMMM.......",
    "BBmmmmmmmmmmmmH..",
    "BBmmmmmmm........",
    "BBmmmmmmmmmmH....",
    "BBmmm.mmm........",
    "BBm...mmmmmm.....",
    "BB...............",
]


def mask_wing(v, ry, rz, rows, skin, bone, claw=FANG):
    cols = {'B': bone, 'M': skin, 'm': mul(skin, 0.74), 'H': mul(skin, 1.28), 'C': claw}
    tall = len(rows)
    for r, line in enumerate(rows):
        for c, ch in enumerate(line):
            if ch != '.':
                for part, x in ((SIDE_NEAR, PW - 2), (SIDE_FAR, 1)):
                    v.put(x, ry + tall - 1 - r, rz + c, cols[ch], part)


def fl_bat():
    v = Vx(PW, PD)
    body, wing, bone = C('#33283a'), C('#3d1e30'), C('#17101a')
    v.ell((PM, 8.0, 13.5), (2.8, 3.1, 4.2), body)                       # corpo tozzo
    v.ell((PM, 8.8, 8.8), (2.5, 2.6, 2.7), mul(body, 1.12))             # testa grossa, in avanti
    v.box(PM - 1, 6, 5, 2, 2, 2, mul(body, 0.9))                        # il muso
    for x in (PM - 3, PM + 1):                                          # orecchie come corna, all'indietro
        v.line((x, 10, 9.5), (x, 14, 11.5), bone, BODY, 2)
    for z in (6, 7, 8):
        both_sides(v, 10, z, BROW)                                      # fronte pesante
    both_sides(v, 9, 7, C('#d83020'))
    both_sides(v, 6, 5, FANG)
    both_sides(v, 5, 6, FANG)
    both_sides(v, 6, 7, C('#12060a'))
    for z in (12, 15):
        v.box(PM - 1, 3, z, 2, 2, 1, mul(body, 0.75))
        v.box(PM - 1, 3, z - 1, 2, 1, 1, FANG)                          # artigli
    v.line((PM - 1, 7, 17), (PM - 1, 4, 21), mul(body, 0.8), BODY, 2)   # coda corta e grossa
    mask_wing(v, 10, 13, WING_BAT, C('#34121c'), C('#573840'))
    return v


def fl_crow():
    v = Vx(PW, PD)
    black, sheen = C('#1b1d26'), C('#2b3040')
    v.ell((PM, 9.0, 13.5), (2.6, 3.0, 4.6), black)                      # corpo pieno
    v.ell((PM, 10.8, 9.0), (2.2, 2.4, 2.4), sheen)                      # testa incassata
    v.ell((PM, 7.8, 11.0), (2.0, 2.2, 2.4), mul(black, 1.25))           # il petto arruffato
    beak = C('#6a6252')
    v.box(PM - 1, 10, 4, 2, 2, 3, beak)                                 # becco grosso, a uncino
    v.box(PM - 1, 9, 4, 2, 1, 1, mul(beak, 0.8))
    v.box(PM - 1, 8, 4, 2, 1, 1, mul(beak, 0.65))
    v.box(PM - 1, 9, 5, 2, 1, 2, mul(beak, 0.55))
    for z in (7, 8, 9):
        both_sides(v, 12, z, BROW)
    both_sides(v, 11, 8, C('#c83020'))
    for i in range(4):                                                  # coda a ventaglio, sfrangiata
        v.line((PM - 1, 9 - i * 0.6, 17), (PM - 1, 11 - i * 1.9, 23 - (i % 2) * 2), mul(black, 0.9 + 0.12 * (i % 2)), BODY, 2)
    for z in (12, 15):
        v.box(PM - 1, 5, z, 2, 2, 1, C('#4a4234'))
        v.box(PM - 1, 4, z - 1, 2, 1, 2, FANG)
    mask_wing(v, 11, 13, WING_CROW, C('#222838'), C('#0c0e14'))
    return v


def fl_harpy():
    v = Vx(PW, PD)
    skin, plume, hair = C('#8a8a7c'), C('#332836'), C('#141018')
    v.ell((PM, 8.4, 13.2), (2.8, 3.4, 3.8), plume)                      # corpo di piume, tozzo
    v.ell((PM, 9.4, 10.6), (2.3, 2.6, 2.2), C('#3c2426'))               # il busto fasciato di stracci
    v.ell((PM, 13.2, 9.2), (2.3, 2.5, 2.4), skin)                       # il capo
    v.box(PM - 1, 11, 6, 2, 2, 1, mul(skin, 0.85))                      # naso a uncino
    v.box(PM - 1, 11, 6, 2, 1, 1, mul(skin, 0.7))
    for z in (7, 8, 9):
        both_sides(v, 14, z, BROW)
    both_sides(v, 13, 8, C('#d0a828'))
    for z in (7, 8):
        both_sides(v, 11, z, C('#2a080c'))
    both_sides(v, 12, 7, FANG)
    v.ell((PM, 15.2, 10.6), (2.7, 1.8, 2.8), hair)                      # capelli lunghi, tirati dal vento
    for i in range(4):
        v.line((PM - 1, 15 - i, 12), (PM - 1, 16 - i * 2.0, 17 + (i % 2) * 2), mul(hair, 1.0 + 0.25 * (i % 2)), BODY, 2)
    for i in range(3):                                                  # penne della coda
        v.line((PM - 1, 7 - i * 0.5, 16), (PM - 1, 7 - i * 2.0, 22 - i), mul(plume, 0.85 + 0.15 * i), BODY, 2)
    leg = C('#5c5030')
    for z in (11, 14):                                                  # zampe grosse con gli artigli in avanti
        v.line((PM - 1, 6, z), (PM - 1, 3, z - 2), leg, BODY, 2)
        v.box(PM - 1, 2, z - 4, 2, 1, 3, leg)
        for k in (0, 2):
            v.box(PM - 1, 1, z - 4 + k, 2, 1, 1, FANG)
    mask_wing(v, 10, 13, WING_HARPY, C('#3a283c'), C('#160c18'))
    return v


def fl_gargoyle():
    v = Vx(PW, PD)
    stone, dark, wing = C('#55545c'), C('#37363e'), C('#3f3d48')
    v.ell((PM, 9.0, 14.0), (3.4, 3.6, 4.2), stone)                      # bacino e schiena
    v.ell((PM, 10.6, 11.0), (3.6, 3.6, 3.2), mul(stone, 1.08))          # petto largo
    v.ell((PM, 13.6, 8.0), (2.8, 2.7, 2.8), stone)                      # testa
    v.box(PM - 2, 11, 4, 4, 2, 3, mul(stone, 1.12))                     # muso
    v.box(PM - 2, 10, 4, 4, 1, 3, dark)                                 # mascella sporgente
    for z in (4, 6):
        both_sides(v, 10, z, FANG)
        both_sides(v, 11, z, C('#16101a'))
    for z in (5, 6, 7, 8):
        both_sides(v, 15 if z > 5 else 14, z, BROW)
    both_sides(v, 14, 7, C('#e08a18'))
    horn = C('#2a2830')
    for x in (PM - 3, PM + 1):                                          # corna ricurve
        v.line((x, 15, 8), (x, 18, 10), horn, BODY, 2)
        v.line((x, 18, 10), (x, 18, 13), horn, BODY, 2)
    for y, z in ((11, 13), (10, 14), (9, 14), (8, 15), (12, 10), (11, 10)):
        both_sides(v, y, z, dark)                                       # crepe nella pietra
    for x in (PM - 4, PM + 2):
        v.line((x, 10, 10), (x, 6, 8), mul(stone, 0.92), BODY, 2)        # braccia piegate
        v.box(x, 5, 6, 2, 2, 3, stone)
        v.box(x, 4, 6, 2, 1, 1, FANG)
        v.box(x, 4, 8, 2, 1, 1, FANG)
        v.ell((x + 1.0, 7.0, 15.5), (1.4, 2.8, 2.4), mul(stone, 0.9))    # cosce raccolte
        v.line((x, 5, 15), (x, 2, 13), dark, BODY, 2)
        v.box(x, 1, 11, 2, 2, 3, mul(stone, 0.85))
        v.box(x, 0, 11, 2, 1, 1, FANG)
    v.line((PM - 1, 8, 18), (PM - 1, 4, 22), dark, BODY, 2)             # coda di pietra con la punta a freccia
    v.line((PM - 1, 4, 22), (PM - 1, 6, 25), dark, BODY, 2)
    v.box(PM - 1, 6, 25, 2, 3, 2, mul(dark, 1.2))
    mask_wing(v, 10, 14, WING_GARGOYLE, C('#28222e'), C('#605b68'))
    return v


MAKERS.update({'bat': fl_bat, 'crow': fl_crow, 'harpy': fl_harpy, 'gargoyle': fl_gargoyle})


def save(name, v, out):
    im = Image.new('RGBA', (v.w, H * v.d), (0, 0, 0, 0))
    for (x, y, z), col in v.v.items():
        im.putpixel((x, z * H + (H - 1 - y)), col)
    im.save(os.path.join(out, name + '.png'))


def draw_view(v, axis, k=10):
    """vista di prova: da davanti (axis 0) o dal fianco destro (axis 1)"""
    wide = v.w if axis == 0 else v.d
    im = Image.new('RGBA', (wide * k, H * k), (58, 54, 68, 255))
    d = ImageDraw.Draw(im)
    for a in range(wide):
        for y in range(H):
            line = [(z, v.v.get((a, y, z))) for z in range(v.d)] if axis == 0 else [(x, v.v.get((x, y, a))) for x in range(v.w - 1, -1, -1)]
            for _, col in line:
                if col:
                    px = a if axis == 0 else v.d - 1 - a
                    d.rectangle([px * k, (H - 1 - y) * k, px * k + k - 1, (H - 1 - y) * k + k - 1], fill=col[:3] + (255,))
                    break
    return im


if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else '.'
    os.makedirs(out, exist_ok=True)
    made = []
    for name, fn in MAKERS.items():
        v = fn()
        save(name, v, out)
        made.append((name, v))
    if '--preview' in sys.argv:
        pf = sys.argv[sys.argv.index('--preview') + 1]
        k = 10
        cell = (W + D + 4) * k
        cols = 7
        cell = (26 + D + 4) * k
        pv = Image.new('RGBA', (cols * cell, ((len(made) + cols - 1) // cols) * (H + 3) * k), (58, 54, 68, 255))
        d = ImageDraw.Draw(pv)
        for i, (name, v) in enumerate(made):
            x, y = (i % cols) * cell, (i // cols) * (H + 3) * k
            pv.paste(draw_view(v, 0, k), (x + k, y + 2 * k))
            pv.paste(draw_view(v, 1, k), (x + (v.w + 2) * k, y + 2 * k))
            d.text((x + k, y + 4), name, fill=(255, 255, 0))
        pv.save(pf)
    print('ok', len(made))
