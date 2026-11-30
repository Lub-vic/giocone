"""Montaggio del trailer: fotogrammi registrati -> correzione colore, tagli, scritte da sala giochi, musica e suoni.
Uso: python monta.py <cartella_fotogrammi> <musica.mp3> <ffmpeg.exe> <uscita.mp4> [--anteprima foglio.png]"""
import glob, os, re, subprocess, sys, wave
import numpy as np
from PIL import Image, ImageDraw

REC, MUSIC, FFMPEG, OUT = sys.argv[1:5]
PREVIEW = sys.argv[sys.argv.index('--anteprima') + 1] if '--anteprima' in sys.argv else ''
W, H, FPS = 1920, 1080, 30
HERE = os.path.dirname(os.path.abspath(__file__))

# ------------------------------------------------------------------ il carattere a pixel del gioco
src = open(os.path.join(HERE, '..', 'pixel_font.py'), encoding='utf-8').read()
GLYPHS = {m.group(2): m.group(3).split() for m in re.finditer(r"""^\s+(['"])(.)\1: "([01 ]+)",""", src, re.M)}


def text_mask(s):
    cols = len(s) * 6 - 1
    a = np.zeros((7, cols), np.uint8)
    for i, ch in enumerate(s):
        rows = GLYPHS.get(ch.upper())
        if rows:
            for y, row in enumerate(rows):
                for x, bit in enumerate(row):
                    if bit == '1':
                        a[y, i * 6 + x] = 255
    return a


def grad(h, stops):
    ys = np.linspace(0, 1, h)
    return np.stack([np.interp(ys, [p for p, _ in stops], [c[k] for _, c in stops]) for k in range(3)], 1).astype(np.uint8)


PALETTES = {
    'oro': [(0, (255, 250, 190)), (0.45, (255, 205, 40)), (0.55, (255, 120, 20)), (1, (190, 30, 10))],
    'neon': [(0, (225, 255, 255)), (0.45, (60, 225, 255)), (0.55, (150, 90, 255)), (1, (255, 40, 190))],
    'verde': [(0, (235, 255, 200)), (0.5, (110, 255, 60)), (1, (10, 130, 60))],
    'rosso': [(0, (255, 225, 200)), (0.5, (255, 60, 40)), (1, (140, 0, 20))],
    'cromo': [(0, (255, 255, 255)), (0.42, (120, 190, 255)), (0.5, (30, 30, 90)), (0.58, (255, 110, 200)), (1, (255, 225, 130))],
}


def word(s, unit, palette):
    """scritta da cabinato: riempimento sfumato, bordo nero spesso, ombra colorata in basso a destra"""
    m = np.kron(text_mask(s), np.ones((unit, unit), np.uint8))
    pad = unit * 3
    m = np.pad(m, pad)
    h, w = m.shape

    def shift(a, dx, dy):
        return np.roll(np.roll(a, dy, 0), dx, 1)

    edge = m.copy()
    o = max(2, unit * 2 // 3)
    for dx in (-o, 0, o):
        for dy in (-o, 0, o):
            edge = np.maximum(edge, shift(m, dx, dy))
    deep = shift(edge, unit, unit)
    out = np.zeros((h, w, 4), np.uint8)
    out[deep > 0] = (70, 8, 60, 255)
    out[edge > 0] = (8, 4, 14, 255)
    fill = grad(7 * unit, PALETTES[palette])
    rows = np.zeros((h, 3), np.uint8)
    rows[pad:pad + 7 * unit] = fill
    ys, xs = np.nonzero(m)
    out[ys, xs, :3] = rows[ys]
    out[ys, xs, 3] = 255
    # il riflesso in cima a ogni lettera
    top = (m > 0) & (shift(m, 0, max(2, unit // 3)) == 0)
    out[top] = (255, 255, 255, 255)
    return Image.fromarray(out, 'RGBA')


# ------------------------------------------------------------------ scaletta
def frames_of(scene, tag):
    return sorted(glob.glob('%s/%s/%s_*.jpg' % (REC, scene, tag)))


# (scena, serie, da quale secondo, durata, correzione: gamma, saturazione, entrata)
CUTS = [
    ('villaggio', 'f', 0.2, 2.4, 0.66, 1.05, 'dal_nero'),
    # il gioco dall'alto: l'eroe cammina nei biomi e combatte un nemico alla volta
    ('biomi', 'villaggio', 0.9, 2.7, 0.76, 1.15, 'lampo'),
    ('biomi', 'bosco', 0.3, 2.7, 0.66, 1.12, 'taglio'),
    ('biomi', 'rovine', 0.2, 2.7, 0.66, 1.15, 'taglio'),
    ('lato', 'cavaliere', 0.1, 2.4, 0.74, 1.15, 'taglio'),
    # a 12,8 secondi la musica esplode: da qui e' fantascienza
    ('rapimento', 'f', 0.9, 3.2, 0.86, 1.15, 'strappo'),
    ('radura', 'scontro', 2.0, 2.7, 0.82, 1.18, 'lampo'),
    ('volo', 'f', 2.0, 2.8, 0.80, 1.18, 'taglio'),
    ('auto', 'f', 1.0, 2.1, 0.80, 1.18, 'taglio'),
    ('ottanta', 'mitra', 0.55, 2.4, 0.84, 1.28, 'strappo'),
    ('prima', 'f', 3.15, 1.8, 0.88, 1.15, 'taglio'),
]
TITLE_T = 2.8
# inquadrature strette dove i personaggi sono piccoli: (ingrandimento, punto da tenere al centro)
CLOSE = {('lato', 'f'): (1.38, 0.50, 0.60), ('lato', 'gargoyle'): (1.34, 0.46, 0.55), ('lato', 'cavaliere'): (1.42, 0.50, 0.60),
         ('biomi', 'villaggio'): (1.18, 0.50, 0.50), ('biomi', 'bosco'): (1.18, 0.50, 0.50), ('biomi', 'rovine'): (1.18, 0.50, 0.50)}

# (secondo, durata, testo, grandezza, colori, x, y)  x e y sono il centro, in frazioni dello schermo
WORDS = [
    (0.8, 1.3, '1 PLAYER START', 9, 'oro', 0.5, 0.84),
    (3.0, 0.9, 'FIGHT!', 20, 'rosso', 0.5, 0.2),
    (8.4, 1.0, 'POWER UP!', 15, 'verde', 0.28, 0.18),
    (11.0, 1.2, 'BOSS!', 28, 'rosso', 0.5, 0.2),
    (14.4, 1.2, 'WARNING!', 20, 'rosso', 0.5, 0.83),
    (16.6, 1.1, 'LEVEL UP!', 17, 'neon', 0.5, 0.16),
    (19.5, 1.2, 'BONUS STAGE', 14, 'neon', 0.5, 0.83),
    (22.0, 1.0, 'TURBO!', 20, 'oro', 0.7, 0.2),
    (24.1, 1.4, '1985', 34, 'neon', 0.5, 0.2),
]


def timeline():
    t = 0.0
    out = []
    for c in CUTS:
        out.append((t, t + c[3], c))
        t += c[3]
    return out, t


LINE, BODY_END = timeline()
TOTAL = BODY_END + TITLE_T


def grade(img, gamma, sat):
    lut = [int(round(255 * ((i / 255.0) ** gamma))) for i in range(256)]
    img = img.point(lut * 3)
    a = np.asarray(img).astype(np.float32)
    lum = a @ np.array([0.299, 0.587, 0.114], np.float32)
    a = lum[..., None] + (a - lum[..., None]) * sat
    a = (a - 118.0) * 1.07 + 118.0
    return np.clip(a, 0, 255)


_cache = {}


def source(path):
    if path not in _cache:
        if len(_cache) > 6:
            _cache.clear()
        im = Image.open(path).convert('RGB')
        _cache[path] = im if im.size == (W, H) else im.resize((W, H), Image.LANCZOS)
    return _cache[path]


def split_rgb(a, k):
    out = a.copy()
    out[..., 0] = np.roll(a[..., 0], k, 1)
    out[..., 2] = np.roll(a[..., 2], -k, 1)
    return out


def scene_frame(t):
    for start, end, c in LINE:
        if start <= t < end:
            break
    scene, tag, skip, dur, gamma, sat, entry = c
    files = frames_of(scene, tag)
    if not files:
        raise SystemExit('mancano i fotogrammi di %s/%s' % (scene, tag))
    age = t - start
    i = min(len(files) - 1, int(round((skip + age) * FPS)))
    im = source(files[i])
    # un lento ingrandimento tiene viva ogni inquadratura
    z = 1.0 + 0.035 * (age / dur)
    if entry in ('lampo', 'strappo') and age < 0.25:
        z += 0.07 * (1 - age / 0.25)
    close, cx, cy = CLOSE.get((scene, tag), (1.0, 0.5, 0.5))
    z *= close
    cw, ch = W / z, H / z
    left = min(max(W * cx - cw / 2, 0), W - cw)
    top = min(max(H * cy - ch / 2, 0), H - ch)
    im = im.resize((W, H), Image.BILINEAR, box=(left, top, left + cw, top + ch))
    a = grade(im, gamma, sat)
    if entry == 'dal_nero':
        a *= min(1.0, age / 0.8)
    elif entry == 'lampo' and age < 0.2:
        a = a + (255 - a) * (0.75 * (1 - age / 0.2))
    elif entry == 'strappo' and age < 0.45:
        k = 1 - age / 0.45
        a = split_rgb(a, int(34 * k))
        rng = np.random.default_rng(int(t * FPS))
        for _ in range(int(14 * k)):
            y = int(rng.integers(0, H - 40))
            hh = int(rng.integers(8, 40))
            a[y:y + hh] = np.roll(a[y:y + hh], int(rng.integers(-160, 160) * k), 1)
        if age < 0.12:
            a = a + (255 - a) * (1 - age / 0.12)
    if t >= 23.7:      # nel tratto anni '80: le righe del tubo catodico
        a[::4] *= 0.78
    return a


def title_frame(age):
    back = frames_of('radura', 'entrata')
    im = source(back[min(len(back) - 1, int((4.2 + age * 0.35) * FPS))])
    a = grade(im, 0.95, 1.15) * 0.34
    # la griglia all'orizzonte
    horizon = int(H * 0.66)
    pink = np.array([255, 40, 190], np.float32)
    for k in range(14):
        p = ((k + age * 1.6) % 14) / 14.0
        y = horizon + int(p * p * (H - horizon))
        a[y:y + 3] = a[y:y + 3] * (1 - 0.7 * p) + pink * 0.7 * p
    for k in range(-14, 15):
        ys = np.arange(horizon, H)
        xs = (W / 2 + k * (ys - horizon) * 0.55 + k * 14).astype(int)
        ok = (xs >= 0) & (xs < W - 2)
        for d in range(2):
            a[ys[ok], xs[ok] + d] = a[ys[ok], xs[ok] + d] * 0.55 + pink * 0.45
    a[::4] *= 0.8
    canvas = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')
    name = word('TEMPORAMA', 26, 'cromo')
    z = 1.0 + 1.6 * max(0.0, 1 - age / 0.28) ** 2
    big = name.resize((int(name.width * z), int(name.height * z)), Image.NEAREST)
    canvas.alpha_composite(big, ((W - big.width) // 2, int(H * 0.40) - big.height // 2)) if big.width <= W else canvas.alpha_composite(
        big.crop(((big.width - W) // 2, 0, (big.width + W) // 2, big.height)), (0, int(H * 0.40) - big.height // 2))
    if age > 0.9 and int(age * 3.2) % 2 == 0:
        go = word('PRESS START', 10, 'oro')
        canvas.alpha_composite(go, ((W - go.width) // 2, int(H * 0.78)))
    a = np.asarray(canvas.convert('RGB')).astype(np.float32)
    if age < 0.16:
        a = a + (255 - a) * (1 - age / 0.16)
    if age > TITLE_T - 0.35:
        a *= max(0.0, (TITLE_T - age) / 0.35)
    return a


_words = {}


def add_words(canvas, t):
    for at, dur, text, unit, pal, fx, fy in WORDS:
        age = t - at
        if not 0 <= age < dur:
            continue
        if age > dur - 0.28 and int(age * 18) % 2:      # se ne va lampeggiando
            continue
        key = (text, unit, pal)
        if key not in _words:
            _words[key] = word(text, unit, pal)
        base = _words[key]
        z = 1.0 + 0.9 * max(0.0, 1 - age / 0.16) ** 2 + (0.06 * max(0.0, 1 - (age - 0.16) / 0.14) if age > 0.16 else 0.0)
        im = base.resize((int(base.width * z), int(base.height * z)), Image.NEAREST) if z > 1.001 else base
        x = int(W * fx - im.width / 2)
        y = int(H * fy - im.height / 2)
        x = max(8, min(W - im.width - 8, x))
        y = max(0, min(H - im.height, y))
        canvas.alpha_composite(im, (x, y))


def render(t):
    if t >= BODY_END:
        return np.clip(title_frame(t - BODY_END), 0, 255).astype(np.uint8)
    a = scene_frame(t)
    canvas = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')
    add_words(canvas, t)
    return np.asarray(canvas.convert('RGB'))


# ------------------------------------------------------------------ audio: il brano del gioco piu' i suoni da cabinato
def jingle(sr, notes, step, vol):
    out = []
    for n in notes:
        t = np.arange(int(sr * step)) / sr
        f = 440.0 * 2 ** ((n - 69) / 12)
        out.append(np.sign(np.sin(2 * np.pi * f * t)) * np.linspace(1, 0.35, t.size))
    return np.concatenate(out) * vol


def soundtrack(path):
    sr = 44100
    raw = subprocess.run([FFMPEG, '-v', 'error', '-i', MUSIC, '-ac', '2', '-ar', str(sr), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    music = np.frombuffer(raw, np.float32).reshape(-1, 2)[:int(TOTAL * sr)].copy()
    if len(music) < int(TOTAL * sr):
        music = np.pad(music, ((0, int(TOTAL * sr) - len(music)), (0, 0)))
    music *= 0.82
    fade = int(1.4 * sr)
    music[-fade:] *= np.linspace(1, 0, fade)[:, None]
    sounds = {'1 PLAYER START': [72, 76, 79, 84], 'FIGHT!': [55, 55, 67], 'COMBO X3': [76, 81, 88], 'POWER UP!': [60, 64, 67, 72, 76, 79, 84],
              'BOSS!': [48, 47, 46, 45, 44, 43], 'WARNING!': [81, 69, 81, 69], 'LEVEL UP!': [67, 72, 76, 79, 84, 88], 'BONUS STAGE': [72, 79, 84, 79, 91],
              'TURBO!': [55, 62, 67, 74, 79], '1985': [60, 67, 72, 76, 79, 84]}
    extra = [(at, sounds[text]) for at, _, text, *_ in WORDS] + [(BODY_END + 0.05, [48, 60, 67, 72, 84]), (BODY_END + 0.95, [88, 91])]
    for at, notes in extra:
        s = jingle(sr, notes, 0.055, 0.11)
        i = int(at * sr)
        s = s[:max(0, len(music) - i)]
        music[i:i + len(s)] += s[:, None]
    music = np.clip(music, -1, 1)
    with wave.open(path, 'wb') as f:
        f.setnchannels(2)
        f.setsampwidth(2)
        f.setframerate(sr)
        f.writeframes((music * 32767).astype(np.int16).tobytes())


if PREVIEW:
    times = [x[0] + x[2][3] * 0.5 for x in LINE] + [BODY_END + 1.6] + [w[0] + 0.45 for w in WORDS]
    times.sort()
    cols = 4
    sheet = Image.new('RGB', (cols * 480, ((len(times) + cols - 1) // cols) * 270))
    d = ImageDraw.Draw(sheet)
    for i, t in enumerate(times):
        sheet.paste(Image.fromarray(render(t)).resize((480, 270)), ((i % cols) * 480, (i // cols) * 270))
        d.text(((i % cols) * 480 + 4, (i // cols) * 270 + 4), '%.1f s' % t, fill=(255, 255, 255))
    sheet.save(PREVIEW)
    print('anteprima', len(times), 'durata totale %.1f s' % TOTAL)
    sys.exit(0)

wav = OUT + '.wav'
soundtrack(wav)
os.makedirs(os.path.dirname(OUT), exist_ok=True)
enc = subprocess.Popen([FFMPEG, '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', '%dx%d' % (W, H), '-r', str(FPS), '-i', '-',
                        '-i', wav, '-c:v', 'libx264', '-preset', 'slow', '-crf', '21', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '192k',
                        '-movflags', '+faststart', '-shortest', OUT], stdin=subprocess.PIPE)
n = int(round(TOTAL * FPS))
for i in range(n):
    enc.stdin.write(render(i / FPS).tobytes())
enc.stdin.close()
enc.wait()
os.remove(wav)
print('fatto', OUT, 'durata %.1f s' % TOTAL, 'uscita', enc.returncode, '%.1f MB' % (os.path.getsize(OUT) / 1e6))
