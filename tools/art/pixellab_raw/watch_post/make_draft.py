"""Rascunho da guarita (init_image do PixelLab): a madeira da tower_hoarding
sem a pedra, a gaiola do lado e pernas de madeira em X desenhadas aqui.
Depois: /v2/map-objects view side, color_image = tower_hoarding + gibbet,
init_image_strength 300 (cabine, seed 22) e 180 (pernas, seed 33); a peça
final junta a cabine de uma com as pernas da outra (linha 69 para baixo)."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
src = np.array(Image.open(Path(__file__).parents[2] / 'props_pixellab' / 'tower_hoarding.png').convert('RGBA'))
H, W = 152, 128
can = np.zeros((H, W, 4), np.uint8)
# hoarding box (x 26..124, y 43..111)
box = src[45:112, 30:125].copy()
# drop grey stone (low saturation) pixels
r, g, b = [box[..., i].astype(float) / 255 for i in range(3)]
mx = np.maximum(np.maximum(r, g), b); mn = np.minimum(np.minimum(r, g), b)
sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
warm = (r - b) > 0.035
stone = ~warm & (sat < 0.22)
# keep darkest outline pixels (mx<0.12)
stone &= mx > 0.12
box[stone] = 0
# cage + beam (x 0..26, y 58..111)
cage = src[58:112, 0:26].copy()
r, g, b = [cage[..., i].astype(float) / 255 for i in range(3)]
mx = np.maximum(np.maximum(r, g), b)
cage_stone = ((r - b) < 0.03) & (mx > 0.25) & (np.arange(26)[None, :] > 19)
cage[cage_stone] = 0
cage[10:, 18:] = 0
ox = W - 95 - 3  # box left
can[2:2 + 67, ox:ox + 95][box[..., 3] > 0] = box[box[..., 3] > 0]
cx = ox - 26 + 26 - 26
# cage hangs off left: place so beam joins box
cpos = ox - 26
sub = can[2 + 13:2 + 13 + 54, cpos:cpos + 26]
cs = cage
m = cs[..., 3] > 0
sub[m] = cs[m]
im = Image.fromarray(can)
d = ImageDraw.Draw(im)
DARK = (28, 20, 18, 255); WOOD = (66, 48, 38, 255); WOOD2 = (82, 60, 46, 255); LITE = (104, 80, 60, 255)
top = 2 + 64; bot = H - 1
L0, L1 = ox + 8, ox + 95 - 16
def post(x):
    d.rectangle([x - 1, top, x + 6, bot], fill=DARK)
    d.rectangle([x, top, x + 5, bot - 1], fill=WOOD)
    d.line([x + 1, top, x + 1, bot - 1], fill=LITE)
    d.line([x + 4, top, x + 4, bot - 1], fill=(60, 42, 30, 255))
    for yy in range(top + 6, bot, 11): d.point((x + 2 + (yy % 3), yy), fill=DARK)
def brace(a, b2):
    d.line([a, b2], fill=DARK, width=5); d.line([a, b2], fill=WOOD2, width=3)
mid = (top + bot) // 2 + 4
brace((L0 + 5, top + 4), (L1, mid)); brace((L1, top + 4), (L0 + 5, mid))
brace((L0 + 5, mid), (L1, bot - 4)); brace((L1, mid), (L0 + 5, bot - 4))
d.rectangle([L0, mid - 2, L1 + 6, mid + 2], fill=DARK); d.rectangle([L0, mid - 1, L1 + 6, mid + 1], fill=WOOD2)
post(L0); post(L1)
# feet stones
d.rectangle([L0 - 3, bot - 3, L0 + 9, bot], fill=(70, 70, 74, 255)); d.rectangle([L1 - 3, bot - 3, L1 + 9, bot], fill=(70, 70, 74, 255))
im.save(Path(__file__).with_name('draft.png'))
