#!/usr/bin/env python3
"""Antes e depois lado a lado. uso: lado.py saida.png altura antes.png depois.png [antes depois ...]"""
import sys
from PIL import Image, ImageDraw, ImageFont
out, height, files = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
font = ImageFont.truetype("/System/Library/Fonts/Helvetica.ttc", 22)
shots = []
for f in files:
    im = Image.open(f).convert("RGB")
    shots.append(im.resize((round(im.width * height / im.height), height), Image.LANCZOS))
gap = 16
sheet = Image.new("RGB", (sum(s.width for s in shots) + gap * (len(shots) + 1), height + 56), (40, 40, 44))
pen, x = ImageDraw.Draw(sheet), gap
for i, s in enumerate(shots):
    pen.text((x, 12), "depois" if i % 2 else "antes", fill="white", font=font)
    sheet.paste(s, (x, 44)); x += s.width + gap
sheet.save(out, optimize=True)
