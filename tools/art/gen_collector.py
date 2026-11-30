"""Gera a folha de sprites da Coletora (assets/sprites/npcs/collector.png).

A negociante do Refúgio: curvada sob uma trouxa enorme, chapéu de aba larga,
lamparina na mão. Só tem a animação parada (8 direções).
"""
from __future__ import annotations

import numpy as np

from common import ASSETS
from rig import Placer, Pose, Skeleton, solve, vec
from sdf import Scene

FRAME_SIZE = (64, 64)
PIVOT = (32, 46)
SCALE = 1.2

ANIMATIONS = {
    "idle": {"frames": 4, "fps": 3, "loop": True},
}


def make_pose(animation: str, frame: int) -> Pose:
    breath = np.sin(2 * np.pi * frame / ANIMATIONS[animation]["frames"])
    pose = Pose(pitch=22.0)
    pose.pelvis = vec(0, 0, 10.6 + 0.25 * breath)
    pose.hand_l = vec(1.5, 4.0, -5.0 + 0.3 * breath)   # segura a lamparina à frente
    pose.hand_r = vec(-1.0, 1.5, -8.5)
    pose.sway = 0.3
    return pose


def dress(scene: Scene, s: Skeleton, place: Placer, pose: Pose) -> None:
    p = place
    back = -s.forward
    for hip, knee, foot in ((s.hip_l, s.knee_l, s.foot_l), (s.hip_r, s.knee_r, s.foot_r)):
        scene.capsule(p(hip), p(knee), 2.0, 1.8, "rags", 0)
        scene.capsule(p(knee), p(foot + vec(0, 0, 1.2)), 1.7, 1.6, "leather", -1)
        scene.capsule(p(foot + vec(0, 0, 1.2)), p(foot + vec(0, 2.0, 1.0)), 1.6, 1.4, "leather", -2)
    # Casacão comprido.
    scene.capsule(p(s.pelvis + s.spine * 1.0), p(s.chest), 3.8, 4.1, "moss", 0)
    scene.capsule(p(s.pelvis + s.spine * 1.5), p(s.pelvis - s.spine * 5.0 + back * 0.6), 4.0, 4.6, "moss", -1)
    belt = s.pelvis + s.spine * 2.2
    scene.capsule(p(belt - s.side * 1.7), p(belt + s.side * 1.7), 3.5, 3.5, "leather", 1)
    # A trouxa: maior que ela, amarrada com corda, panelas penduradas.
    pack = s.chest + back * 4.6 + s.spine * 1.0
    scene.ellipsoid(p(pack), (4.6, 4.6, 6.0), "wood", 3)
    scene.sphere(p(pack + s.spine * 4.6), 3.2, "bone", 0)
    scene.capsule(p(pack - s.side * 4.2), p(pack + s.side * 4.2), 1.0, 1.0, "bone", 2)
    scene.sphere(p(pack + s.side * 4.6 - s.spine * 2.0), 1.6, "steel", 2)
    scene.sphere(p(pack - s.side * 4.6 - s.spine * 1.0), 1.4, "steel", 0)
    # Cabeça enfaixada e chapéu de aba larga.
    scene.sphere(p(s.head), 3.3, "bone", 0)
    scene.sphere(p(s.head + s.forward * 1.5 - s.spine * 0.6), 2.6, "skin", -1)
    scene.ellipsoid(p(s.head + s.spine * 2.3), (6.0, 6.0, 1.1), "stone_dark", 1)
    scene.sphere(p(s.head + s.spine * 3.4), 2.7, "stone_dark", 2)
    for shoulder, elbow, hand in ((s.shoulder_l, s.elbow_l, s.hand_l), (s.shoulder_r, s.elbow_r, s.hand_r)):
        scene.capsule(p(shoulder), p(elbow), 1.9, 1.7, "moss", 1)
        scene.capsule(p(elbow), p(hand), 1.4, 1.3, "moss", -1)
        scene.sphere(p(hand), 1.3, "skin", 0)
    # Lamparina.
    lamp = s.hand_l - vec(0, 0, 2.6)
    scene.capsule(p(s.hand_l), p(lamp + vec(0, 0, 1.0)), 0.5, 0.5, "iron", 2)
    scene.sphere(p(lamp), 1.5, "fire", 2, emissive=True, priority=True)


def frame_scene(animation: str, frame: int, direction: int) -> Scene:
    pose = make_pose(animation, frame)
    scene = Scene()
    dress(scene, solve(pose), Placer(direction), pose)
    return scene


def main(preview_dir=None, only=None):
    import sheet
    print("Coletora:")
    out = (preview_dir or ASSETS / "sprites" / "npcs")
    out.mkdir(parents=True, exist_ok=True)
    return sheet.build("gen_collector", out / "collector.png", out / "collector.json", only)


if __name__ == "__main__":
    import sys
    from pathlib import Path
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else None, sys.argv[2:] or None)
