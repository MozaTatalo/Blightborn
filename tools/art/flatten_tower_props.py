"""Põe em vista lateral pura a alavanca da Torre do Carrasco, que o PixelLab
entregou em três quartos (Italo, 2026-12-15: "troncos em outra perspectiva").
O cepo foi gerado de novo no PixelLab, já de lado (map-objects, view side,
sem init_image, color_image = a peça antiga, text_guidance_scale 10): bruto
em pixellab_raw/tower_props/chopping_block_side.png.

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
    """O cepo do PixelLab vem com terra solta espalhada embaixo: com ela a
    base do recorte fica mais baixa que o tronco e ele parece flutuar
    (Italo, 2026-12-15). Corta tudo abaixo da última linha cheia do tronco."""
    raw = np.array(Image.open(RAW / "chopping_block_side.png").convert("RGBA"))
    solid = raw[..., 3] > 127
    rows = solid.sum(axis=1)
    base = int(np.flatnonzero(rows >= rows.max() * 0.85)[-1])
    raw[base + 1:] = 0
    Image.fromarray(raw).save(OUT / "chopping_block.png")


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
    print("alavanca em vista lateral")
