"""Monta a tira das quatro casas de habilidade.

Entrada: assets/ui/hud/skill_slot.png, a casa fina avulsa (de build_hud.py).
Saída: assets/ui/hud/skill_strip_thin.png com as quatro casas lado a lado, e
imprime os vãos para copiar em src/ui/hud/skill_bar.gd (FIRST_HOLE, STEP).

Precisa de numpy, Pillow e scipy.

Uso: python tools/art/build_skill_slots.py
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/ui/hud"
ALPHA_MIN = 40
# Folga entre duas casas, em px da arte.
THIN_GAP = 6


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


if __name__ == "__main__":
    thin()
