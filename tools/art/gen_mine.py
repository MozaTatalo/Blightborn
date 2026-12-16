"""Peças da mina dos Túneis desenhadas por script (vista lateral pura).

``mine_frame``: escora de madeira da galeria cavada (dois esteios e a
travessa, com mão-francesa nos cantos). Feita por script em vez de no
PixelLab porque lá ela saía com a travessa em 3/4 ou virava forca.
Grava em ``props_pixellab/`` para entrar no atlas pelo gen_props.py.
"""

from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image

from common import RAMPS, hash2

OUT = Path(__file__).parent / "props_pixellab"
WOOD = [tuple(int(c * 0.78) for c in rgb) for rgb in RAMPS["wood"]]
LINE = (14, 10, 9)
IRON = RAMPS["iron"]


def _timber(canvas: np.ndarray, x0: int, y0: int, x1: int, y1: int, seed: int, vertical: bool) -> None:
    """Uma peça de madeira bruta: luz na beira de cima/esquerda, veio no
    comprimento, contorno escuro."""
    for y in range(y0, y1):
        for x in range(x0, x1):
            across = (x - x0) / max(1, x1 - x0 - 1) if vertical else (y - y0) / max(1, y1 - y0 - 1)
            along = y if vertical else x
            lane = x if vertical else y
            tone = 4 - int(across * 3.2)
            grain = hash2(lane, along // 7, seed)
            if grain > 0.78:
                tone -= 1
            if hash2(lane, along, seed + 1) > 0.95:
                tone -= 1
            canvas[y, x] = (*WOOD[max(1, min(5, tone))], 255)
    canvas[y0:y1, x0] = (*LINE, 255)
    canvas[y0:y1, x1 - 1] = (*LINE, 255)
    canvas[y0, x0:x1] = (*LINE, 255)
    canvas[y1 - 1, x0:x1] = (*LINE, 255)


def _brace(canvas: np.ndarray, x: int, y: int, length: int, direction: int, seed: int) -> None:
    """Mão-francesa de 45° (4 px de grossura)."""
    for step in range(length):
        for thick in range(5):
            px, py = x + direction * step, y + step + thick - 2
            if 0 <= py < canvas.shape[0] and 0 <= px < canvas.shape[1]:
                edge = thick in (0, 4)
                tone = 3 - (thick > 2) + (hash2(step // 5, thick, seed) > 0.8) * -1
                canvas[py, px] = (*(LINE if edge else WOOD[max(1, tone)]), 255)


def _nail(canvas: np.ndarray, x: int, y: int) -> None:
    canvas[y, x] = (*IRON[4], 255)
    canvas[y + 1, x] = (*IRON[1], 255)


def mine_frame() -> Image.Image:
    width, height = 108, 136
    canvas = np.zeros((height, width, 4), dtype=np.uint8)
    post, cap = 12, 15
    left, right = 10, width - 10 - post
    _timber(canvas, left, cap - 3, left + post, height, 7, True)
    _timber(canvas, right, cap - 3, right + post, height, 11, True)
    _timber(canvas, 0, 0, width, cap, 5, False)
    _brace(canvas, left + post + 20, cap - 1, 22, -1, 3)
    _brace(canvas, right - 21, cap - 1, 22, 1, 9)
    # Cunhas entre a travessa e a rocha, e os pregos.
    for wx in (30, 70):
        canvas[0:1, wx:wx + 9] = (*LINE, 255)
    for x in (left + 3, left + post - 4, right + 3, right + post - 4):
        _nail(canvas, x, 5)
        _nail(canvas, x, 9)
    # Pé do esteio meio enterrado: a base escurece.
    for y in range(height - 6, height):
        fade = (y - (height - 6)) / 6.0
        rows = canvas[y, :, :3].astype(np.float64) * (1.0 - 0.45 * fade)
        canvas[y, :, :3] = rows.astype(np.uint8)
    return Image.fromarray(canvas, "RGBA")


def main() -> None:
    mine_frame().save(OUT / "mine_frame.png")
    print("mine_frame.png")


if __name__ == "__main__":
    main()
