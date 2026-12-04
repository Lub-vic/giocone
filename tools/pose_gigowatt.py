"""Le POSE CHIAVE delle braccia di Gigowatt (cinematica diretta: angoli della spalla e del gomito, niente bersagli da
inseguire). Per ogni posa si cerca la combinazione di angoli che porta la mano dove deve stare, con il gomito e le
ossa fuori dai pilastri della cella campanaria e fuori dalla campana. Misure del corpo (origine = bocca della campana,
x verso l'esterno del braccio destro, y in su, z verso Kilgore) e dei pilastri come in climb_gigowatt.gd.
Uso: python tools/pose_gigowatt.py  -> stampa le righe da incollare in POSES."""
import math
import itertools

UPPER, FORE = 104.0, 110.0
SH = (82.0, 98.0, 0.0)                  # spalla destra
PILLAR = (147.0, 193.0, -17.0, 17.0)    # pilastro destro nel corpo a riposo (cella larga 1,35): x da, x a, z da, z a


def arm(yaw, elev, twist, bend):
    """angoli in gradi -> (gomito, mano). yaw in avanti, elev in su, twist ruota il piano del gomito, bend piega"""
    y, e, tw, b = (math.radians(v) for v in (yaw, elev, twist, bend))
    a = (math.cos(e) * math.cos(y), math.sin(e), math.cos(e) * math.sin(y))
    side = norm(cross(a, (0.0, 1.0, 0.0)))
    up2 = cross(side, a)
    bdir = tuple(up2[k] * math.cos(tw) + side[k] * math.sin(tw) for k in range(3))
    f = tuple(a[k] * math.cos(b) + bdir[k] * math.sin(b) for k in range(3))
    elbow = tuple(SH[k] + a[k] * UPPER for k in range(3))
    hand = tuple(elbow[k] + f[k] * FORE for k in range(3))
    return elbow, hand


def cross(p, q):
    return (p[1] * q[2] - p[2] * q[1], p[2] * q[0] - p[0] * q[2], p[0] * q[1] - p[1] * q[0])


def norm(p):
    n = math.sqrt(sum(c * c for c in p)) or 1.0
    return tuple(c / n for c in p)


def solid(q, r):
    x, y, z = q
    if PILLAR[0] - r < x < PILLAR[1] + r and PILLAR[2] - r < z < PILLAR[3] + r:
        return True
    if -6.0 < y < 112.0:
        rad = 72.0 + (30.0 - 72.0) * min(1.0, max(0.0, y / 110.0))
        if math.hypot(x, z) < rad + r * 0.5:
            return True
    return False


def hits(a, b, r, skip):
    n = 0
    for k in range(9):
        t = skip + (0.95 - skip) * k / 8.0
        if solid(tuple(a[i] + (b[i] - a[i]) * t for i in range(3)), r):
            n += 1
    return n


def solve(name, want, prefer_bend=60.0, allow_touch=False):
    best = None
    for yaw, elev, twist, bend in itertools.product(range(-60, 121, 5), range(-80, 91, 5), range(-90, 181, 15), range(10, 141, 5)):
        elbow, hand = arm(yaw, elev, twist, bend)
        err = math.dist(hand, want)
        bad = hits(SH, elbow, 10.0, 0.3) + hits(elbow, hand, 8.0, 0.0 if not allow_touch else 0.0)
        cost = err + bad * 60.0 + abs(bend - prefer_bend) * 0.15 + abs(twist) * 0.02
        if best is None or cost < best[0]:
            best = (cost, (yaw, elev, twist, bend), elbow, hand, err, bad)
    c, p, elbow, hand, err, bad = best
    print('\t"%s": [%d, %d, %d, %d],      # mano a %.0f dal punto voluto, ossa nei solidi: %d' % (name, *p, err, bad))
    return p


print("const POSES := {")
solve("aggrappato", (140.0, 30.0, 12.0), 70.0)       # la mano sulla faccia interna del pilastro
solve("evoca", (128.0, 285.0, 60.0), 25.0)            # alta a V verso il temporale, davanti ai pilastri
solve("punta", (150.0, 10.0, 175.0), 15.0)            # tesa verso Kilgore, in avanti e in basso, senza toccare terra
solve("tuono", (165.0, -10.0, 195.0), 8.0)            # il colpo secco: ancora piu' tesa
solve("catene", (80.0, 175.0, 8.0), 70.0)              # stretta alla catena sopra la spalla
solve("trascinato", (120.0, 170.0, -70.0), 40.0)       # nel pendolo, indietro e in alto
print("}")
