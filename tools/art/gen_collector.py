"""Gera a folha de sprites da Coletora (assets/sprites/npcs/collector.png).

A negociante do Refúgio: curvada sob uma trouxa enorme, casacão verde-petróleo
em tiras com barra dourada, colar de moedas, chapéu de aba larga e ponta
torta, um corvo pousado na trouxa e um cajado alto com a lamparina pendurada. Só tem a
animação parada (8 direções).
"""
from __future__ import annotations

import numpy as np

from common import ASSETS
from gear import cloth, cloth_points, tatters
from rig import Placer, Pose, Skeleton, solve, vec
from sdf import Scene

FRAME_SIZE = (112, 128)
PIVOT = (56, 98)
SCALE = 1.6
RIM_LIGHT = True
DRAMATIC = True
#: Enquadramento do retrato provisório (gen_portraits.py).
PORTRAIT = {"scale": 3.8, "offset": (0, -2)}

ANIMATIONS = {
    "idle": {"frames": 6, "fps": 4, "loop": True},
}


def make_pose(animation: str, frame: int) -> Pose:
    phase = 2 * np.pi * frame / ANIMATIONS[animation]["frames"]
    breath = np.sin(phase)
    pose = Pose(pitch=22.0)
    pose.pelvis = vec(0, 0, 10.6 + 0.25 * breath)
    pose.hand_l = vec(2.0, 4.5, -3.0 + 0.3 * breath)   # segura o cajado à frente
    pose.hand_r = vec(-1.0, 1.5, -8.5)
    pose.sway = 0.4 + 0.3 * np.sin(phase - 1.0)
    pose.swirl = 0.9 * np.sin(phase - 0.6)             # a lamparina balança no gancho
    pose.flutter = phase
    return pose


def dress(scene: Scene, s: Skeleton, place: Placer, pose: Pose) -> None:
    """Veste o esqueleto: casacão em tiras, a trouxa maior que ela, o chapéu
    de aba larga e o cajado com a lamparina pendurada."""
    p = place
    back = -s.forward
    for hip, knee, foot in ((s.hip_l, s.knee_l, s.foot_l), (s.hip_r, s.knee_r, s.foot_r)):
        scene.capsule(p(hip), p(knee), 2.0, 1.8, "rags", 0)
        scene.capsule(p(knee), p(foot + vec(0, 0, 1.2)), 1.7, 1.6, "leather", -1)
        scene.capsule(p(foot + vec(0, 0, 1.2)), p(foot + vec(0, 2.0, 1.0)), 1.6, 1.4, "leather", -2)
    _coat(scene, s, p, pose)
    _pack(scene, s, p, pose)
    # Cabeça enfaixada, cachecol puído e chapéu de aba larga com a copa torta.
    scene.sphere(p(s.head), 3.3, "bone", 0)
    scene.sphere(p(s.head + s.forward * 1.5 - s.spine * 0.6), 2.6, "skin", -1)
    # Uma moeda de ouro costurada sobre o olho esquerdo; o outro olha de dentro das faixas.
    scene.sphere(p(s.head + s.forward * 3.6 + s.side * 1.2 - s.spine * 0.2), 0.9, "gold", 2, priority=True, metal=True)
    scene.sphere(p(s.head + s.forward * 3.7 - s.side * 1.2 - s.spine * 0.2), 0.55, "stone_dark", -3, priority=True)
    scene.mark("head", p(s.head))
    scene.capsule(p(s.neck - s.side * 1.6 - s.spine * 0.4), p(s.neck + s.side * 1.6 - s.spine * 0.4), 3.2, 3.2, "crimson", 0)
    scene.ellipsoid(p(s.head + s.spine * 2.3), (7.4, 7.4, 1.1), "midnight", -1)
    scene.capsule(p(s.head + s.spine * 3.0), p(s.head + s.spine * 7.0 + back * 1.2 + s.side * 0.6), 2.8, 1.5, "midnight", 0)
    scene.capsule(p(s.head + s.spine * 7.0 + back * 1.2 + s.side * 0.6), p(s.head + s.spine * 9.6 + back * 4.4 + s.side * 2.0), 1.5, 0.4, "midnight", 1)  # ponta torta
    scene.sphere(p(s.head + s.spine * 3.2 + s.forward * 2.9), 0.9, "gold", 1, priority=True, metal=True)
    for shoulder, elbow, hand in ((s.shoulder_l, s.elbow_l, s.hand_l), (s.shoulder_r, s.elbow_r, s.hand_r)):
        scene.capsule(p(shoulder), p(elbow), 2.0, 1.8, "teal", 0)
        scene.capsule(p(elbow), p(hand), 1.5, 1.4, "teal", -1)
        scene.sphere(p(hand), 1.4, "bone", -1)   # mãos enfaixadas
    _staff(scene, s, p, pose)


def _coat(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    back = -s.forward
    scene.capsule(p(s.pelvis + s.spine * 1.0), p(s.chest), 3.8, 4.2, "teal", 0)
    scene.capsule(p(s.pelvis + s.spine * 1.5), p(s.pelvis - s.spine * 3.0 + back * 0.6), 4.0, 4.4, "teal", -1)
    for offset, scale, tone in ((-3.0, 0.9, 0), (0.0, 1.0, -2), (3.0, 0.82, -1)):
        top = s.pelvis + s.side * offset + back * 1.8
        line = cloth_points(top, back, s.side, (float(top[2]) - 1.6) * scale, 0.5 + pose.sway, offset * 0.3, lift=0.8, steps=3,
                            ripple=0.5, phase=pose.flutter + offset)
        cloth(scene, p, line, s.side, 2.4, 3.0, "teal", tone, 0.95)
        scene.slab(p(line[-1] - s.side * 2.9), p(line[-1] + s.side * 2.9), p(vec(0, 0, 1)), 0.45, 0.45, 0.55, "gold", -1, priority=True)
        tatters(scene, p, line[-1], back, s.side, 2.6, (1.8, 0.8) if offset else (0.8, 2.2), pose.sway, "teal", tone - 1)
    belt = s.pelvis + s.spine * 2.2
    scene.capsule(p(belt - s.side * 1.7), p(belt + s.side * 1.7), 3.6, 3.6, "leather", 1)
    scene.sphere(p(belt + s.forward * 3.6), 1.0, "gold", 1, priority=True, metal=True)
    # Colar de moedas atravessado no peito.
    for step in range(5):
        at = s.chest + s.forward * 4.2 + s.side * (2.6 - 1.3 * step) - s.spine * (0.6 + 1.1 * (2 - abs(2 - step)))
        scene.sphere(p(at), 0.7, "gold", 1, priority=True, metal=True)
    # Bolsas e as urnas de cinza que ela troca.
    scene.sphere(p(belt - s.side * 3.8 + s.forward * 1.6 - s.spine * 1.0), 1.7, "leather", 2)
    scene.capsule(p(belt + s.side * 3.9 + s.forward * 1.4 - s.spine * 0.4), p(belt + s.side * 3.9 + s.forward * 1.4 - s.spine * 2.6), 1.3, 1.5, "chalk", -1)


def _pack(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    """A trouxa: maior que ela, amarrada em cruz, com esteira, panelas e ossos pendurados."""
    back = -s.forward
    pack = s.chest + back * 4.8 + s.spine * 1.4
    scene.ellipsoid(p(pack), (5.0, 5.0, 6.6), "wood", 3)
    scene.sphere(p(pack + s.spine * 5.2), 3.4, "bone", 0)
    scene.capsule(p(pack + s.spine * 8.4 - s.side * 4.6), p(pack + s.spine * 8.4 + s.side * 4.6), 1.7, 1.7, "grass_dead", 2)  # esteira
    scene.capsule(p(pack - s.side * 4.7), p(pack + s.side * 4.7), 1.0, 1.0, "bone", 2)
    scene.capsule(p(pack + back * 4.6 + s.spine * 5.0), p(pack + back * 4.6 - s.spine * 5.0), 0.9, 0.9, "bone", 2)
    swing = 0.5 * pose.swirl
    scene.sphere(p(pack + s.side * (5.2 + swing) - s.spine * 2.4), 1.8, "steel", 0, metal=True)
    scene.sphere(p(pack - s.side * (5.2 - swing) - s.spine * 1.2), 1.5, "steel", -1, metal=True)
    # O corvo que anda com ela, pousado no alto da trouxa.
    perch = pack + s.spine * 10.4
    scene.ellipsoid(p(perch + vec(0, 0, 1.2)), (1.7, 1.7, 2.1), "midnight", -2)
    scene.sphere(p(perch + vec(0, 0, 3.4) + s.forward * 0.9), 1.3, "midnight", -1)
    scene.capsule(p(perch + vec(0, 0, 3.3) + s.forward * 2.0), p(perch + vec(0, 0, 3.0) + s.forward * 3.4), 0.5, 0.2, "gold", 0, priority=True)
    scene.capsule(p(perch + vec(0, 0, 1.0) - s.forward * 1.2), p(perch + vec(0, 0, 0.2) - s.forward * 3.6), 0.9, 0.4, "midnight", -2)
    scene.capsule(p(pack - s.side * 4.0 + back * 3.0 - s.spine * 3.0), p(pack - s.side * (4.2 - swing) + back * 3.4 - s.spine * 7.0), 0.7, 0.9, "bone", 1, priority=True)


def _staff(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    """Cajado mais alto que o chapéu, com o gancho e a lamparina balançando."""
    foot = s.hand_l - vec(0, 0, float(s.hand_l[2]))
    top = s.hand_l + vec(0, 0, 19.0)
    scene.capsule(p(foot), p(top), 0.85, 0.75, "wood", 1, priority=True)
    hook = top + s.side * 3.6 + vec(0, 0, 0.6)
    scene.capsule(p(top), p(hook), 0.75, 0.6, "wood", 2, priority=True)
    lamp = hook - vec(0, 0, 3.4) + s.side * pose.swirl * 0.9
    scene.capsule(p(hook), p(lamp + vec(0, 0, 1.4)), 0.45, 0.45, "iron", 2, priority=True)
    scene.sphere(p(lamp + vec(0, 0, 1.9)), 1.2, "gold", -1, priority=True, metal=True)
    scene.sphere(p(lamp), 1.9, "fire", 2, emissive=True, priority=True)
    scene.sphere(p(lamp - vec(0, 0, 1.9)), 0.8, "iron", 1, priority=True)
    scene.mark("glow", p(lamp))


def build_scene(animation: str, frame: int, place) -> Scene:
    """Monta o quadro com um posicionador qualquer (o retrato usa um próprio)."""
    pose = make_pose(animation, frame)
    scene = Scene()
    dress(scene, solve(pose), place, pose)
    return scene


def frame_scene(animation: str, frame: int, direction: int) -> Scene:
    return build_scene(animation, frame, Placer(direction))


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
