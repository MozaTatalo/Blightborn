"""Junta as capturas de tools/tests/room_shots.gd num retrato só da sala.

Uso: python tools/tests/room_stitch.py /tmp/sala saida.png

O nome de cada captura diz onde a câmera estava. Só a altura da fila mais alta vale (a
câmera encosta no teto); nas outras o número vem com a folga do piso da
câmera, então elas são postas a distâncias iguais entre o fundo e o alto.
"""
import re
import sys
from pathlib import Path

from PIL import Image

folder, target = Path(sys.argv[1]), sys.argv[2]
rows: dict[int, list] = {}
for path in sorted(folder.glob("x*_y*_*.png")):
    match = re.match(r"x\d+_y(\d+)_(-?\d+)_(-?\d+)", path.stem)
    image = Image.open(path).convert("RGB")
    # A janela pode ser maior que a tela do jogo (640 px): a posição acompanha.
    scale = image.width / 640
    rows.setdefault(int(match.group(1)), []).append(
        (round(int(match.group(2)) * scale), round(int(match.group(3)) * scale), image))
width = max(x + image.width for tiles in rows.values() for x, _, image in tiles)
tile_height = rows[0][0][2].height
height = tile_height * len(rows)
sheet = Image.new("RGB", (width, height))
for x, _, image in rows[0]:
    sheet.paste(image, (x, height - tile_height))
top = height - tile_height
order = sorted(rows)
highest = rows[order[-1]][0][1]
for step, row in enumerate(order[1:], start=1):
    # As filas ficam a distâncias iguais entre o fundo e o alto da sala.
    best = max(height - tile_height - round(highest * step / (len(order) - 1)), 0)
    upper = Image.new("RGB", (width, tile_height))
    for x, _, image in rows[row]:
        upper.paste(image, (x, 0))
    # Só o que está acima da fila de baixo: o chão dela fica por cima.
    sheet.paste(upper.crop((0, 0, width, top - best)), (0, best))
    top = best
sheet = sheet.crop((0, top, width, height))
sheet.save(target)
print(target, sheet.size)
