"""Il logo TEMPORAMA del trailer per la schermata del titolo. Uso: python logo.py <uscita.png>"""
import os, re, sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, 'monta.py'), encoding='utf-8').read()
a, b = src.index('# ------------------------------------------------------------------ il carattere'), src.index('# ------------------------------------------------------------------ scaletta')
exec(src[a:b])
logo = word('TEMPORAMA', 5, 'cromo')
logo.crop(logo.getbbox()).save(sys.argv[1])
print(Image.open(sys.argv[1]).size)
