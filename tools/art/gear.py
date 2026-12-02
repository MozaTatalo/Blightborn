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
                 swirl: float = 0.0, lift: float = 0.0, steps: int = 4, ripple: float = 0.0,
                 phase: float = 0.0) -> list[np.ndarray]:
    """Linha de um pano pendurado em ``top``: cai com a gravidade, abre para
    trás com ``sway`` e gira para o lado com ``swirl``, mais na ponta.
    ``ripple`` é a onda do vento que corre de cima para baixo (``phase``)."""
    points = []
    for index in range(steps + 1):
        t = index / steps
        drop = length * t * (1.0 - 0.035 * abs(sway) * t)
        wave = ripple * t * np.sin(phase - 2.4 * np.pi * t)
        points.append(top + DOWN * drop + back * (lift * t + sway * t ** 1.6 + wave)
                      + side * (swirl * t ** 2 + 0.5 * ripple * t * np.cos(phase - 2.4 * np.pi * t)))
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


def cape(scene: Scene, place: Placer, top: np.ndarray, back: np.ndarray, side: np.ndarray, length: float,
         sway: float, swirl: float, outer: str, lining: str, phase: float = 0.0, ripple: float = 0.9,
         width: float = 3.6, flare: float = 1.5, shade: int = 0) -> None:
    """Capa longa de três panos com forro de outra cor: por trás se vê o
    pano de fora, pela frente o forro. Barra rasgada e vento correndo nela."""
    for offset, scale, tone, lift in ((-1.0, 0.92, shade, 1.2), (0.0, 1.0, shade - 1, 2.2), (1.0, 0.85, shade + 1, 1.2)):
        line = cloth_points(top + side * offset * width * 0.72, back, side, length * scale, sway,
                            swirl + offset * width * 0.5, lift=lift, ripple=ripple, phase=phase + offset * 0.9)
        cloth(scene, place, line, side, width * 0.62, width * 0.62 * flare, outer, tone, 0.85)
        inner = [point - back * 0.95 for point in line[1:]]
        cloth(scene, place, inner, side, width * 0.6, width * 0.6 * flare, lining, tone - shade, 0.6)
        tatters(scene, place, line[-1], back, side, width * 0.8, (2.6, 0.9) if offset else (1.1, 3.0), sway, outer, tone - 1)


def ring(scene: Scene, place: Placer, center: np.ndarray, axis_a: np.ndarray, axis_b: np.ndarray, radius: float,
         thickness: float, material: str, tone: int = 0, segments: int = 10) -> list[np.ndarray]:
    """Aro de metal no plano (axis_a, axis_b). Devolve os pontos do aro."""
    points = [center + (axis_a * np.cos(angle) + axis_b * np.sin(angle)) * radius
              for angle in np.linspace(0, 2 * np.pi, segments, endpoint=False)]
    for index, point in enumerate(points):
        scene.capsule(place(point), place(points[(index + 1) % segments]), thickness, thickness, material, tone,
                      priority=True, metal=True)
    return points
