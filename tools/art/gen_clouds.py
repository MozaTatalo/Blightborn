"""Gera as nuvens do céu (assets/stage/clouds.png): uma faixa que repete na
horizontal, branca com transparência em degraus pontilhados. O jogo a tinge
com a cor do céu da hora e a faz correr devagar (ver StageBackdrop).

Uso: python tools/art/gen_clouds.py
"""
from __future__ import annotations

import numpy as np

from common import ASSETS, save_png

SIZE = (640, 150)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
#: Degraus de transparência (sem gradiente liso).
STEPS = 4


def _periodic_noise(width: int, height: int, cell: int, seed: int) -> np.ndarray:
    """Ruído de valor que emenda na horizontal (a faixa repete sem costura)."""
    rng = np.random.default_rng(seed)
    cols, rows = width // cell, height // cell + 2
    grid = rng.random((rows, cols))
    y, x = np.mgrid[0:height, 0:width]
    gx, gy = x / cell, y / cell
    x0, y0 = np.floor(gx).astype(int), np.floor(gy).astype(int)
    fx, fy = gx - x0, gy - y0
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a, b = grid[y0, x0 % cols], grid[y0, (x0 + 1) % cols]
    c, d = grid[y0 + 1, x0 % cols], grid[y0 + 1, (x0 + 1) % cols]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def clouds(seed: int = 91) -> np.ndarray:
    width, height = SIZE
    y, x = np.mgrid[0:height, 0:width]
    # Bancos largos e deitados: o ruído é esticado na horizontal.
    stretched = np.zeros((height, width))
    for cell, weight, s in ((160, 0.55, 0), (80, 0.28, 1), (40, 0.12, 2), (20, 0.05, 3)):
        tall = _periodic_noise(width, height * 3, cell, seed + s)
        stretched += tall[(y * 3) % (height * 3), x] * weight
    # Some para cima e para baixo: a faixa não tem borda reta.
    band = np.sin(np.clip(y / (height - 1), 0, 1) * np.pi) ** 0.8
    level = np.clip((stretched - 0.5) * 4.2, 0, 1) * band
    # Barriga plana: a base de cada nuvem é mais marcada que o topo.
    stepped = np.clip(np.floor(level * STEPS + BAYER[y % 4, x % 4] * 0.9), 0, STEPS) / STEPS
    image = np.zeros((height, width, 4), dtype=np.uint8)
    image[..., :3] = 255
    image[..., 3] = (stepped * 255).astype(np.uint8)
    return image


if __name__ == "__main__":
    save_png(clouds(), ASSETS / "stage" / "clouds.png")
    print("clouds.png")
