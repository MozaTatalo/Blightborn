"""Fogo do F despertado (Aurélio): copia as folhas de chama da Pira
(assets/vfx/fire_*.png) trocando a rampa laranja de 6 tons por uma rampa
branco-dourada de 6 tons. Mesmo desenho, outra cor: o despertado não se
confunde com a Pira comum. Uso: python tools/art/gen_fire_gold.py"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2] / "assets" / "vfx"
FIRE = [(107, 26, 6), (160, 50, 8), (210, 86, 12), (240, 138, 28), (251, 192, 64), (255, 240, 160)]
GOLD = [(150, 104, 36), (208, 160, 64), (240, 204, 104), (252, 232, 160), (255, 248, 212), (255, 255, 244)]
SWAP = dict(zip(FIRE, GOLD))

for name in ("small", "mid", "tall", "pillar"):
    image = Image.open(ROOT / f"fire_{name}.png").convert("RGBA")
    pixels = image.load()
    for y in range(image.height):
        for x in range(image.width):
            r, g, b, a = pixels[x, y]
            if a and (r, g, b) in SWAP:
                pixels[x, y] = SWAP[(r, g, b)] + (a,)
    out = ROOT / f"fire_{name}_gold.png"
    image.save(out)
    print(out)
