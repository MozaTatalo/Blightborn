"""Gera a folha de sprites da Penitente (assets/sprites/heroes/penitent.png).

Mesmo esqueleto e mesmas poses do Andarilho (gen_hero.py); muda a roupa e a
arma. Hábito de estopa clara manchado, capuz, máscara de ferro, faixas de
sangue nos braços e um malho pesado de duas mãos.
"""
from __future__ import annotations

import numpy as np

from common import ASSETS
from gen_hero import ANIMATIONS, FRAME_SIZE, PIVOT, SCALE, make_pose  # noqa: F401 (lidos pelo sheet.py)
from rig import Placer, Pose, Skeleton, solve, unit, vec
from sdf import Scene


def dress(scene: Scene, s: Skeleton, place: Placer, pose: Pose) -> None:
    p = place
    back = -s.forward
    for hip, knee, foot in ((s.hip_l, s.knee_l, s.foot_l), (s.hip_r, s.knee_r, s.foot_r)):
        ankle = foot + vec(0, 0, 1.4)
        scene.capsule(p(hip), p(knee), 2.1, 1.9, "chalk", -2)
        scene.capsule(p(knee), p(ankle), 1.7, 1.5, "rags", 0)
        scene.capsule(p(ankle), p(foot + vec(0, 2.0, 1.1)), 1.5, 1.3, "skin", -2)  # descalça
    # Hábito: tronco largo e saia comprida que balança.
    scene.capsule(p(s.pelvis + s.spine * 1.0), p(s.chest), 3.9, 4.3, "chalk", -1)
    scene.capsule(p(s.pelvis + s.spine * 1.5), p(s.pelvis - s.spine * 6.0 + back * (0.6 + 0.6 * pose.sway)), 4.0, 5.0, "chalk", -2)
    # Corda na cintura e a barra suja de sangue.
    belt = s.pelvis + s.spine * 2.2
    scene.capsule(p(belt - s.side * 1.8), p(belt + s.side * 1.8), 3.5, 3.5, "wood", 2)
    hem = s.pelvis - s.spine * 6.4 + back * (0.6 + 0.6 * pose.sway)
    scene.capsule(p(hem - s.side * 1.5), p(hem + s.side * 1.5), 4.4, 4.4, "blood", 2)
    # Capuz claro e a máscara de ferro: o rosto nunca aparece.
    scene.sphere(p(s.head), 3.8, "chalk", 0)
    scene.sphere(p(s.head + back * 1.5 + s.spine * 0.8), 3.3, "chalk", -1)
    scene.sphere(p(s.head + s.forward * 1.7 - s.spine * 0.5), 2.9, "iron", 2)
    scene.capsule(p(s.head + s.forward * 3.9 + s.spine * 0.3 - s.side * 1.3), p(s.head + s.forward * 3.9 + s.spine * 0.3 + s.side * 1.3), 0.7, 0.7, "stone_dark", -3)
    # Braços: mangas largas e faixas de sangue nos antebraços.
    for shoulder, elbow, hand in ((s.shoulder_l, s.elbow_l, s.hand_l), (s.shoulder_r, s.elbow_r, s.hand_r)):
        scene.capsule(p(shoulder), p(elbow), 2.1, 1.9, "chalk", 0)
        scene.capsule(p(elbow), p(hand), 1.5, 1.3, "gore", 1)
        scene.sphere(p(hand), 1.4, "skin", 0)
    # Vela votiva presa ao cinto (o ponto de luz dela).
    scene.sphere(p(s.pelvis + s.side * 4.1 + s.forward * 1.2 + s.spine * 0.6), 1.3, "fire", 1, emissive=True, priority=True)
    # Malho: cabo comprido e cabeça de ferro com sangue seco.
    w = s.weapon
    cross = unit(np.cross(w, s.spine) if abs(float(w @ s.spine)) < 0.95 else np.cross(w, s.forward))
    scene.capsule(p(s.hand_r - w * 3.0), p(s.hand_r + w * 12.5), 0.85, 0.85, "wood", 1, priority=True)
    head = s.hand_r + w * 13.5
    scene.capsule(p(head - cross * 2.6), p(head + cross * 2.6), 2.5, 2.5, "iron", 3, priority=True)
    scene.sphere(p(head + cross * 2.9), 1.5, "blood", 3, priority=True)


def frame_scene(animation: str, frame: int, direction: int) -> Scene:
    pose = make_pose(animation, frame)
    scene = Scene()
    dress(scene, solve(pose), Placer(direction), pose)
    return scene


def main(preview_dir=None, only=None):
    import sheet
    print("Penitente:")
    if preview_dir:
        return sheet.build("gen_penitent", preview_dir / "penitent.png", preview_dir / "penitent.json", only)
    return sheet.build("gen_penitent", ASSETS / "sprites" / "heroes" / "penitent.png", ASSETS / "sprites" / "heroes" / "penitent.json")


if __name__ == "__main__":
    import sys
    from pathlib import Path
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else None, sys.argv[2:] or None)
