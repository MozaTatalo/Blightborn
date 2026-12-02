"""Efeitos de habilidade em pixel art, quadro a quadro (assets/vfx).

- fire_small.png, fire_mid.png, fire_tall.png, fire_pillar.png: chamas em
  laço de quatro tamanhos, com a mesma rampa de cor dos braseiros. O jogo monta paredes,
  colunas e incêndios pondo várias lado a lado (ver src/vfx/pyre_fx.gd).

Cada folha tem FRAMES quadros na horizontal; a âncora é a base, ao centro.
"""
from __future__ import annotations

import numpy as np

from common import ASSETS, RAMPS, save_png

FRAMES = 8
#: nome -> (largura, altura, línguas no topo)
SIZES = {"fire_small": (16, 24, 1), "fire_mid": (24, 44, 2), "fire_tall": (36, 96, 3), "fire_pillar": (48, 200, 3)}


def flame_sheet(width: int, height: int, tongues: int, seed: int) -> np.ndarray:
    """Chama em laço feita de labaredas: bolhas de calor nascem na base,
    sobem balançando e encolhem. Somadas e cortadas em faixas de cor dão a
    chama de pixel art clássica, com línguas que se soltam no topo."""
    sheet = np.zeros((height, width * FRAMES, 4), dtype=np.uint8)
    ramp = RAMPS["fire"]
    rng = np.random.default_rng(seed)
    count = 6 + tongues * 6
    start = (rng.permutation(count) + rng.random(count) * 0.6) / count  # fases espalhadas: nunca pulsa junto
    lane = (rng.random(count) - 0.5) * 0.9             # coluna onde nasce (-1..1)
    reach = 0.55 + 0.45 * rng.random(count)            # até onde sobe (fração da altura)
    reach[:tongues] = 1.0                              # as línguas principais vão ao topo
    lane[:tongues] = (np.arange(tongues) - (tongues - 1) / 2) * 0.5
    size = 0.42 + 0.30 * rng.random(count)
    wobble = rng.random(count) * 2 * np.pi
    py, px = np.mgrid[0:height, 0:width]
    fx = px + 0.5 - width / 2
    fy = height - 0.5 - py                             # 0 na base
    half = width / 2
    for frame in range(FRAMES):
        field = np.zeros((height, width))
        # Brasa fixa na base: o pé da chama não pisca.
        base = 1.0 - (fx / (half * 0.86)) ** 2 - (fy / (half * 1.5)) ** 2
        field += np.clip(base, 0, 1) * 0.9
        for index in range(count):
            life = (frame / FRAMES + start[index]) % 1.0
            cy = life * reach[index] * (height - half * 0.3)
            cx = lane[index] * half * (1 - 0.6 * life) + np.sin(life * 5.0 + wobble[index]) * half * 0.22 * life
            radius = half * size[index] * (1 - life) ** 0.45 * (0.75 + 0.25 * min(life * 6, 1))
            if radius < 0.8:
                continue
            # Labareda mais alta que larga, com a ponta para cima.
            dy = (fy - cy) / (radius * 2.4)
            dx = fx - cx
            squeeze = radius * np.clip(1 - np.maximum(dy, 0) * 0.55, 0.25, 1)
            blob = 1 - (dx / squeeze) ** 2 - dy ** 2
            field += np.clip(blob, 0, 1) * (0.9 - 0.35 * life)
        cell = sheet[:, frame * width:(frame + 1) * width]
        # O fogo esfria subindo: o miolo claro fica embaixo.
        heat = field * (1.0 - 0.5 * fy / height)
        body = field > 0.22
        # Contorno escuro de 1 px: é o que faz a chama ler como desenho.
        edge = np.zeros_like(body)
        edge[1:, :] |= body[:-1, :]
        edge[:-1, :] |= body[1:, :]
        edge[:, 1:] |= body[:, :-1]
        edge[:, :-1] |= body[:, 1:]
        edge &= ~body
        cell[edge, :3] = ramp[1]
        cell[edge, 3] = 255
        for threshold, tone in ((0.0, 2), (0.55, 3), (1.05, 4), (1.7, 5), (2.5, 6)):
            mask = body & (heat > threshold)
            cell[mask, :3] = ramp[tone]
            cell[mask, 3] = 255
    return sheet


def main() -> None:
    print("Efeitos em pixel art:")
    for seed, (name, (width, height, tongues)) in enumerate(SIZES.items()):
        save_png(flame_sheet(width, height, tongues, seed * 11 + 3), ASSETS / "vfx" / f"{name}.png")


if __name__ == "__main__":
    main()
