"""Gera a folha de sprites da Penitente (assets/sprites/heroes/penitent.png).

Capuz alto e pontudo de penitente, máscara de ferro, hábito de estopa com um
escapulário cor de sangue, correntes cruzadas no peito, velas votivas acesas
no ombro e um malho de duas mãos com cravo.

As poses vêm de hero_poses.py (com as duas mãos no cabo); aqui só fica a roupa.
"""
from __future__ import annotations

import numpy as np

from common import ASSETS
from gear import cloth, cloth_points, tatters
from hero_poses import ANIMATIONS, FRAME_SIZE, PIVOT, SCALE, SHOULDER, make_pose  # noqa: F401 (lidos pelo sheet.py)
from rig import Placer, Pose, Skeleton, solve, unit, vec
from sdf import Scene

RIM_LIGHT = True


def dress(scene: Scene, s: Skeleton, place: Placer, pose: Pose) -> None:
    """Veste o esqueleto, de baixo para cima."""
    p = place
    _legs(scene, s, p)
    _habit(scene, s, p, pose)
    _hood(scene, s, p)
    _arms(scene, s, p)
    _candles(scene, s, p)
    _maul(scene, s, p)


def _legs(scene: Scene, s: Skeleton, p: Placer) -> None:
    for hip, knee, foot in ((s.hip_l, s.knee_l, s.foot_l), (s.hip_r, s.knee_r, s.foot_r)):
        ankle = foot + vec(0, 0, 1.4)
        scene.capsule(p(hip), p(knee), 2.2, 2.0, "chalk", -2)
        scene.capsule(p(knee), p(ankle), 1.8, 1.6, "rags", 0)
        scene.capsule(p(ankle), p(foot + vec(0, 2.0, 1.1)), 1.6, 1.4, "skin", -2)  # descalça


def _habit(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    back = -s.forward
    scene.capsule(p(s.pelvis + s.spine * 1.0), p(s.chest), 4.0, 4.5, "chalk", -1)
    # Saia comprida: três panos atrás e dos lados, barra em tiras sujas de sangue.
    waist = s.pelvis + s.spine * 1.0
    length = max(float(waist[2]) - 1.4, 3.0)
    scene.capsule(p(waist), p(s.pelvis - s.spine * 3.0), 4.2, 4.6, "chalk", -2)
    for offset, scale, tone in ((-3.0, 0.92, -1), (0.0, 1.0, -2), (3.0, 0.85, 0)):
        top = waist + s.side * offset + back * 1.6
        line = cloth_points(top, back, s.side, length * scale, 0.6 + 0.8 * pose.sway, pose.swirl * 0.7 + offset * 0.35, lift=0.8)
        cloth(scene, p, line, s.side, 2.4, 3.1, "chalk", tone, 1.0)
        tatters(scene, p, line[-1], back, s.side, 2.8, (1.8, 0.7) if offset else (0.8, 2.2), pose.sway, "blood", 3)
    # Escapulário: a faixa de sangue seco que desce pela frente.
    front = cloth_points(s.chest + s.forward * 4.3 - s.spine * 1.0, back, s.side, float(s.chest[2]) - 4.0,
                         -1.0 + 0.5 * pose.sway, pose.swirl * 0.4, steps=3)
    cloth(scene, p, front, s.side, 1.9, 1.5, "gore", 0, 0.7)
    # Corda na cintura, com a ponta do nó pendurada.
    belt = s.pelvis + s.spine * 2.2
    scene.capsule(p(belt - s.side * 1.9), p(belt + s.side * 1.9), 3.8, 3.8, "wood", 2)
    scene.capsule(p(belt - s.side * 3.6 + s.forward * 2.0), p(belt - s.side * 4.2 + s.forward * 2.2 - vec(0, 0, 4.5)), 0.8, 0.6, "wood", 3)
    # Correntes cruzadas no peito.
    for sign in (1.0, -1.0):
        scene.capsule(p(s.chest + s.side * 3.4 * sign + s.forward * 3.4 + s.spine * 0.6),
                      p(s.pelvis + s.spine * 3.4 - s.side * 3.0 * sign + s.forward * 3.9), 0.85, 0.85, "iron", 3, metal=True)
    # Murça: a pala do capuz caindo sobre os ombros.
    yoke = s.chest + s.spine * 0.8
    scene.capsule(p(yoke - s.side * 3.9), p(yoke + s.side * 3.9), 3.0, 3.0, "chalk", 0)


def _hood(scene: Scene, s: Skeleton, p: Placer) -> None:
    back = -s.forward
    scene.sphere(p(s.head), 3.9, "chalk", 0)
    scene.sphere(p(s.head + back * 1.5 + s.spine * 0.8), 3.4, "chalk", -1)
    # Capirote: o cone alto, levemente tombado para trás.
    scene.capsule(p(s.head + s.spine * 1.6), p(s.head + s.spine * 6.0 + back * 0.8), 3.2, 1.9, "chalk", 0)
    scene.capsule(p(s.head + s.spine * 6.0 + back * 0.8), p(s.head + s.spine * 10.5 + back * 2.4), 1.9, 0.5, "chalk", 1)
    # Máscara de ferro com a fenda dos olhos: o rosto nunca aparece.
    scene.sphere(p(s.head + s.forward * 1.8 - s.spine * 0.5), 2.9, "iron", 2, metal=True)
    slit = s.head + s.forward * 4.0 + s.spine * 0.3
    scene.capsule(p(slit - s.side * 1.4), p(slit + s.side * 1.4), 0.75, 0.75, "stone_dark", -3)


def _arms(scene: Scene, s: Skeleton, p: Placer) -> None:
    for shoulder, elbow, hand in ((s.shoulder_l, s.elbow_l, s.hand_l), (s.shoulder_r, s.elbow_r, s.hand_r)):
        scene.capsule(p(shoulder), p(elbow), 2.2, 2.3, "chalk", 0)   # manga larga
        scene.capsule(p(elbow), p(hand), 1.6, 1.4, "gore", 1)        # faixas de sangue
        scene.sphere(p(elbow + (hand - elbow) * 0.5), 1.75, "bone", -2)
        scene.sphere(p(hand), 1.5, "skin", 0)


def _candles(scene: Scene, s: Skeleton, p: Placer) -> None:
    """Canga de ferro no ombro esquerdo com três velas votivas acesas."""
    base = s.shoulder_l + s.spine * 1.2 + s.side * 0.6
    scene.sphere(p(base), 2.7, "iron", 1, metal=True)
    for index, (side, forward, height) in enumerate(((1.6, 0.4, 3.4), (-0.4, -1.0, 4.6), (0.2, 1.6, 2.6))):
        foot = base + s.side * side + s.forward * forward + s.spine * 1.6
        tip = foot + vec(0, 0, height)
        scene.capsule(p(foot), p(tip), 0.75, 0.65, "bone", 2, priority=True)
        scene.sphere(p(tip + vec(0, 0, 1.0)), 0.9, "fire", 2 if index == 1 else 1, emissive=True, priority=True)
        if index == 1:
            scene.mark("glow", p(tip + vec(0, 0, 1.0)))


def _maul(scene: Scene, s: Skeleton, p: Placer) -> None:
    w = s.weapon
    cross = unit(np.cross(w, s.spine) if abs(float(w @ s.spine)) < 0.95 else np.cross(w, s.forward))
    hand = s.hand_r
    scene.capsule(p(hand - w * 4.0), p(hand + w * 13.0), 0.9, 0.9, "wood", 1, priority=True)
    scene.sphere(p(hand - w * 4.4), 1.2, "iron", 2, priority=True, metal=True)
    head = hand + w * 14.5
    # Cabeça de ferro com cintas de aço, cravo no topo e sangue seco numa face.
    scene.capsule(p(head - cross * 3.0), p(head + cross * 3.0), 3.0, 3.0, "iron", 2, priority=True, metal=True)
    for sign in (1.0, -1.0):
        scene.sphere(p(head + cross * 3.3 * sign), 2.5, "steel", -2, priority=True, metal=True)
    scene.capsule(p(head + w * 2.4), p(head + w * 6.0), 1.1, 0.2, "steel", 0, priority=True, metal=True)
    scene.sphere(p(head + cross * 4.6), 1.6, "blood", 3, priority=True)
    scene.mark("weapon_base", p(hand + w * 9.0))
    scene.mark("weapon_tip", p(head + w * 4.0))


def frame_scene(animation: str, frame: int, direction: int) -> Scene:
    pose = make_pose(animation, frame, two_handed=True)
    scene = Scene()
    dress(scene, solve(pose, shoulder=SHOULDER), Placer(direction), pose)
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
