"""Schermata di avvio: un panorama preso dal mondo di gioco (la cattedrale al tramonto, camera bassa, senza
interfaccia: assets/ui/splash_sfondo.jpg) e il titolo. Niente di aggiunto alla scena.
Uso: python tools/genera_splash.py  ->  godot/assets/ui/splash.png"""
import os

from PIL import Image, ImageFilter

UI = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'godot', 'assets', 'ui')
W, H = 1920, 1080
LOGO_Y = 62           # nel cielo, sopra la guglia

img = Image.open(os.path.join(UI, 'splash_sfondo.jpg')).convert('RGB').resize((W, H), Image.LANCZOS)
logo = Image.open(os.path.join(UI, 'titolo.png')).convert('RGBA')
logo = logo.resize((logo.width * 4, logo.height * 4), Image.NEAREST)
at = ((W - logo.width) // 2, LOGO_Y)
shadow = Image.new('L', (W, H), 0)
shadow.paste(logo.getchannel('A'), (at[0] + 6, at[1] + 10))
img = Image.composite(Image.new('RGB', (W, H), (4, 2, 12)), img, shadow.filter(ImageFilter.GaussianBlur(14)).point(lambda v: int(v * 0.85)))
img.paste(logo, at, logo)
img.save(os.path.join(UI, 'splash.png'), optimize=True)
print('splash.png')
