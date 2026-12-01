"""Peças de roupa reaproveitáveis dos heróis: panos que balançam.

Tudo recebe pontos locais do personagem (x = esquerda, y = frente, z = cima)
e o ``Placer`` que os leva para o espaço da câmera.
"""
from __future__ import annotations

import numpy as np

from rig import Placer, vec
from sdf import Scene

DOWN = vec(0, 0, -1)


def cloth_points(top: np.ndarray, back: np.ndarray, side: np.ndarray, length: float, sway: float,
                 swirl: float = 0.0, lift: float = 0.0, steps: int = 4) -> list[np.ndarray]:
    """Linha de um pano pendurado em ``top``: cai com a gravidade, abre para
    trás com ``sway`` e gira para o lado com ``swirl``, mais na ponta."""
    points = []
    for index in range(steps + 1):
        t = index / steps
        drop = length * t * (1.0 - 0.035 * abs(sway) * t)
        points.append(top + DOWN * drop + back * (lift * t + sway * t ** 1.6) + side * swirl * t ** 2)
    return points


def cloth(scene: Scene, place: Placer, points: list[np.ndarray], side: np.ndarray, width_top: float,
          width_bottom: float, material: str, tone: int = 0, thickness: float = 0.8) -> None:
    """Veste uma linha de pano com placas, afinando ou abrindo até a ponta."""
    last = len(points) - 1
    across = place(side)
    for index in range(last):
        wa = width_top + (width_bottom - width_top) * index / last
        wb = width_top + (width_bottom - width_top) * (index + 1) / last
        scene.slab(place(points[index]), place(points[index + 1]), across, wa, wb, thickness, material, tone)


def tatters(scene: Scene, place: Placer, hem: np.ndarray, back: np.ndarray, side: np.ndarray, width: float,
            lengths: tuple[float, ...], sway: float, material: str, tone: int = -1) -> None:
    """Tiras rasgadas penduradas na barra de um pano, de comprimentos diferentes."""
    count = len(lengths)
    for index, length in enumerate(lengths):
        offset = (index - (count - 1) / 2) * (2 * width / count)
        start = hem + side * offset
        end = start + DOWN * length + back * (0.25 * sway * (1 + index % 2))
        scene.slab(place(start), place(end), place(side), width / count * 0.8, width / count * 0.35, 0.6, material, tone)
