"""Põe em vista lateral pura duas peças da Torre do Carrasco que o PixelLab
entregou em três quartos (Italo, 2026-12-15: "troncos em outra perspectiva").

    python tools/art/flatten_tower_props.py
    python tools/art/gen_props.py

Parte dos brutos em tools/art/pixellab_raw/tower_props e reaproveita o
próprio desenho: do cepo fica só a casca (sem a face de cima, as raízes e o
cesto); da alavanca, só a face da frente do poste e os ferros, com uma
sapata reta. O que era face de cima vira uma linha de topo.
"""
from __future__ import annotations

import numpy as np
from PIL import Image

from common import ROOT

RAW = ROOT / "tools" / "art" / "pixellab_raw" / "tower_props"
OUT = ROOT / "tools" / "art" / "props_pixellab"
OUTLINE = (22, 15, 13, 255)


def _frame(pixels: np.ndarray) -> np.ndarray:
    """Contorno escuro de 1 px em volta do que é opaco."""
    solid = pixels[..., 3] > 0
    grown = solid.copy()
    grown[1:] |= solid[:-1]
    grown[:-1] |= solid[1:]
    grown[:, 1:] |= solid[:, :-1]
    grown[:, :-1] |= solid[:, 1:]
    out = pixels.copy()
    out[grown & ~solid] = OUTLINE
    return out


def block() -> None:
    raw = np.array(Image.open(RAW / "chopping_block_raw.png").convert("RGBA"))
    # Só a casca, abaixo da face de cima e antes do cesto e das raízes; a
    # outra metade é a mesma casca espelhada.
    half = raw[15:41, 20:44].copy()
    # (deslocada uns pixels para os veios não ficarem simétricos)
    bark = np.concatenate([half, np.roll(half[:, ::-1], 7, axis=1)], axis=1)
    bark[bark[..., 3] < 128] = (58, 40, 30, 255)
    bark[..., 3] = 255
    height, width = bark.shape[:2]
    canvas = np.zeros((height + 8, width + 8, 4), dtype=np.uint8)
    canvas[5:5 + height, 4:4 + width] = bark
    # Pé do tronco: alarga 2 px rente ao chão.
    canvas[height + 1:height + 5, 2:4] = bark[-4:, :2]
    canvas[height + 1:height + 5, 4 + width:6 + width] = bark[-4:, -2:]
    canvas[height + 3:height + 5, 1] = bark[-2:, 0]
    canvas[height + 3:height + 5, 6 + width] = bark[-2:, -1]
    # A boca do corte, de perfil: uma faixa clara fina com o talho do machado.
    canvas[3:5, 4:4 + width] = (150, 126, 96, 255)
    canvas[5, 4:4 + width] = (96, 74, 54, 255)
    middle = 4 + width // 2 - 6
    for depth in range(5):
        canvas[3 + depth, middle - 4 + depth:middle + 5 - depth] = (30, 20, 16, 255)
    # Sangue velho escorrido do talho.
    for column, length in ((middle - 3, 9), (middle - 1, 15), (middle + 1, 12), (middle + 3, 7)):
        canvas[8:8 + length, column] = (92, 22, 22, 255)
    Image.fromarray(_frame(canvas)).save(OUT / "chopping_block.png")


def lever() -> None:
    raw = np.array(Image.open(RAW / "gallows_lever_raw.png").convert("RGBA"))
    post = raw[19:67, 17:48].copy()           # sem a tampa de cima e sem a sapata em perspectiva
    height, width = post.shape[:2]
    canvas = np.zeros((height + 12, width + 12, 4), dtype=np.uint8)
    canvas[4:4 + height, 6:6 + width] = post
    solid = np.flatnonzero((post[..., 3] > 128)[height - 6])
    left, right = 6 + int(solid[0]), 6 + int(solid[-1])
    # Topo reto e sapata reta, de perfil.
    canvas[3:5, left:right + 1] = (150, 126, 96, 255)
    canvas[4 + height:4 + height + 3, left - 5:right + 6] = (104, 82, 60, 255)
    canvas[4 + height + 3:4 + height + 7, left - 5:right + 6] = (66, 48, 36, 255)
    Image.fromarray(_frame(canvas)).save(OUT / "gallows_lever.png")


if __name__ == "__main__":
    block()
    lever()
    print("cepo e alavanca em vista lateral")
