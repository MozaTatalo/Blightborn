"""Monta as tiras das quatro casas de habilidade, uma por estilo.

Entradas:
  assets/ui/hud/skill_slot.png                    casa fina avulsa (de build_hud.py)
  art_src/ui/hud/skill_slots_studs_pixellab.png   casas soltas com cravos nos cantos
  art_src/ui/hud/skill_slots_plate_pixellab.png   régua fina com ponta de lança
(as duas últimas: generate-ui-v2, 512x128)

Saída: assets/ui/hud/skill_strip_<estilo>.png, cada uma com os quatro vãos
quadrados, e imprime os vãos para copiar em src/ui/hud/skill_bar.gd (STYLES).
Casas que vieram deitadas perdem colunas lisas do meio; nada é esticado.

Precisa de numpy, Pillow e scipy.

Uso: python tools/art/build_skill_slots.py
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art_src/ui/hud"
OUT = ROOT / "assets/ui/hud"
ALPHA_MIN = 40
# Folga entre duas casas soltas, em px da arte de cada estilo.
THIN_GAP = 6
STUDS_GAP = 4


def _load(path: Path) -> np.ndarray:
    art = np.array(Image.open(path).convert("RGBA"))
    art[art[..., 3] <= ALPHA_MIN] = 0
    ys, xs = np.nonzero(art[..., 3])
    return art[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def _holes(art: np.ndarray) -> list[tuple[int, int, int, int]]:
    """Vãos fechados (x0, y0, x1, y1 com as pontas), da esquerda para a direita."""
    labels, count = ndimage.label(art[..., 3] == 0)
    outside = set(labels[0]) | set(labels[-1]) | set(labels[:, 0]) | set(labels[:, -1])
    found = []
    for index in range(1, count + 1):
        if index in outside:
            continue
        ys, xs = np.nonzero(labels == index)
        if len(ys) > 150:
            found.append((xs.min(), ys.min(), xs.max(), ys.max()))
    return sorted(found)


def _save(name: str, art: np.ndarray) -> None:
    Image.fromarray(art).save(OUT / f"skill_strip_{name}.png")
    boxes = ", ".join("Rect2(%d, %d, %d, %d)" % (x0, y0, x1 - x0 + 1, y1 - y0 + 1) for x0, y0, x1, y1 in _holes(art))
    print(name, art.shape[1], art.shape[0], "[%s]" % boxes)


def _row(tiles: list[np.ndarray], gap: int) -> np.ndarray:
    height = max(tile.shape[0] for tile in tiles)
    width = sum(tile.shape[1] for tile in tiles) + gap * (len(tiles) - 1)
    sheet = np.zeros((height, width, 4), np.uint8)
    at = 0
    for tile in tiles:
        sheet[:tile.shape[0], at:at + tile.shape[1]] = tile
        at += tile.shape[1] + gap
    return sheet


def thin() -> None:
    tile = np.array(Image.open(OUT / "skill_slot.png").convert("RGBA"))
    _save("thin", _row([tile] * 4, THIN_GAP))


def studs() -> None:
    art = _load(SRC / "skill_slots_studs_pixellab.png")
    solid = art[..., 3] > 0
    tiles = []
    for x0, y0, x1, y1 in _holes(art):
        # A casa inteira: do vão até onde o ferro acaba para cada lado.
        left, right = x0, x1
        while left > 0 and solid[:, left - 1].any():
            left -= 1
        while right < art.shape[1] - 1 and solid[:, right + 1].any():
            right += 1
        tile = art[:, left:right + 1]
        cut = (x1 - x0 + 1) - (y1 - y0 + 1)
        middle = (x0 + x1) // 2 - left
        keep = np.ones(tile.shape[1], bool)
        keep[middle - cut // 2:middle - cut // 2 + max(cut, 0)] = False
        tiles.append(tile[:, keep])
    _save("studs", _row(tiles, STUDS_GAP))


def plate() -> None:
    _save("plate", _load(SRC / "skill_slots_plate_pixellab.png"))


if __name__ == "__main__":
    thin()
    studs()
    plate()
