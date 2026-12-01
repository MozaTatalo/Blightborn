"""Gera a folha de sprites da Penitente (assets/sprites/heroes/penitent.png).

Inquisidora gótica: capuz alto e pontudo de penitente, máscara de ferro,
auréola de ouro com velas votivas acesas atrás da cabeça, hábito de marfim
com bordas douradas, escapulário carmesim, correntes cruzadas no peito, capa
de marfim com forro carmesim e um malho de duas mãos com cintas de ouro e um
turíbulo em brasa pendurado.

As poses vêm de hero_poses.py (com as duas mãos no cabo); aqui só fica a roupa.
"""
from __future__ import annotations

import numpy as np

from common import ASSETS
from gear import cape, cloth, cloth_points, ring, tatters
from hero_poses import ANIMATIONS, FRAME_SIZE, PIVOT, SCALE, SHOULDER, make_pose  # noqa: F401 (lidos pelo sheet.py)
from rig import Placer, Pose, Skeleton, solve, unit, vec
from sdf import Scene
import weapons

RIM_LIGHT = True
DRAMATIC = True
#: Enquadramento do retrato provisório (gen_portraits.py).
PORTRAIT = {"scale": 3.3, "offset": (0, -6)}


def dress(scene: Scene, s: Skeleton, place: Placer, pose: Pose) -> None:
    """Veste o esqueleto, de baixo para cima."""
    p = place
    _legs(scene, s, p)
    _habit(scene, s, p, pose)
    _hood(scene, s, p)
    _halo(scene, s, p)
    _arms(scene, s, p)
    weapons.DRAW.get(weapons.CHOSEN, _maul)(scene, s, p, pose)


def _legs(scene: Scene, s: Skeleton, p: Placer) -> None:
    for hip, knee, foot in ((s.hip_l, s.knee_l, s.foot_l), (s.hip_r, s.knee_r, s.foot_r)):
        ankle = foot + vec(0, 0, 1.4)
        scene.capsule(p(hip), p(knee), 2.1, 1.9, "ivory", -2)
        scene.capsule(p(knee), p(ankle), 1.7, 1.5, "rags", 0)
        scene.capsule(p(ankle), p(foot + vec(0, 2.0, 1.1)), 1.6, 1.4, "skin", -2)  # descalça


def _habit(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    back = -s.forward
    scene.capsule(p(s.pelvis + s.spine * 1.0), p(s.chest), 3.8, 4.4, "ivory", -1)
    # Saia comprida em três panos, com barra dourada e tiras sujas de sangue.
    waist = s.pelvis + s.spine * 1.0
    length = max(float(waist[2]) - 1.4, 3.0)
    scene.capsule(p(waist), p(s.pelvis - s.spine * 3.0), 4.0, 4.4, "ivory", -2)
    for offset, scale, tone in ((-3.0, 0.92, -1), (0.0, 1.0, -2), (3.0, 0.85, 0)):
        top = waist + s.side * offset + back * 1.4
        line = cloth_points(top, back, s.side, length * scale, 0.6 + 0.8 * pose.sway, pose.swirl * 0.7 + offset * 0.35,
                            lift=0.8, ripple=0.5, phase=pose.flutter + offset)
        cloth(scene, p, line, s.side, 2.4, 3.1, "ivory", tone, 1.0)
        scene.slab(p(line[-1] - s.side * 3.0), p(line[-1] + s.side * 3.0), p(vec(0, 0, 1)), 0.5, 0.5, 0.6, "gold", -1, priority=True)
        tatters(scene, p, line[-1], back, s.side, 2.8, (1.8, 0.7) if offset else (0.8, 2.2), pose.sway, "crimson", -1)
    # Escapulário carmesim com o losango dourado no peito.
    front = cloth_points(s.chest + s.forward * 4.3 - s.spine * 1.0, back, s.side, float(s.chest[2]) - 4.0,
                         -1.0 + 0.5 * pose.sway, pose.swirl * 0.4, steps=3, ripple=0.3, phase=pose.flutter)
    cloth(scene, p, front, s.side, 1.9, 1.5, "crimson", 0, 0.7)
    scene.sphere(p(s.chest + s.forward * 4.9 - s.spine * 2.6), 1.0, "gold", 1, priority=True, metal=True)
    # Corda na cintura, com a ponta do nó pendurada.
    belt = s.pelvis + s.spine * 2.2
    scene.capsule(p(belt - s.side * 1.9), p(belt + s.side * 1.9), 3.7, 3.7, "gold", -2)
    scene.capsule(p(belt - s.side * 3.6 + s.forward * 2.0), p(belt - s.side * 4.2 + s.forward * 2.2 - vec(0, 0, 4.5)), 0.8, 0.6, "gold", -1)
    # Correntes cruzadas no peito.
    for sign in (1.0, -1.0):
        scene.capsule(p(s.chest + s.side * 3.4 * sign + s.forward * 3.4 + s.spine * 0.6),
                      p(s.pelvis + s.spine * 3.4 - s.side * 3.0 * sign + s.forward * 3.9), 0.85, 0.85, "iron", 3, metal=True)
    # Murça sobre os ombros e a capa de marfim com forro carmesim.
    yoke = s.chest + s.spine * 0.8
    scene.capsule(p(yoke - s.side * 3.9), p(yoke + s.side * 3.9), 3.0, 3.0, "ivory", 0)
    top = s.neck + back * 2.8 - s.spine * 1.0
    cape(scene, p, top, back, s.side, max(float(top[2]) - 2.4, 4.0), 1.0 + pose.sway, pose.swirl, "ivory", "crimson",
         phase=pose.flutter, ripple=0.9, width=3.8, shade=-1)


def _hood(scene: Scene, s: Skeleton, p: Placer) -> None:
    back = -s.forward
    scene.sphere(p(s.head), 3.8, "ivory", 0)
    scene.sphere(p(s.head + back * 1.5 + s.spine * 0.8), 3.3, "ivory", -1)
    # Capirote: o cone alto, levemente tombado para trás.
    scene.capsule(p(s.head + s.spine * 1.6), p(s.head + s.spine * 6.5 + back * 0.8), 3.1, 1.8, "ivory", 0)
    scene.capsule(p(s.head + s.spine * 6.5 + back * 0.8), p(s.head + s.spine * 12.0 + back * 2.6), 1.8, 0.4, "ivory", 1)
    # Máscara de ferro com a fenda dos olhos e um filete de ouro na testa.
    scene.sphere(p(s.head + s.forward * 1.8 - s.spine * 0.5), 2.9, "iron", 2, metal=True)
    slit = s.head + s.forward * 4.0 + s.spine * 0.3
    scene.capsule(p(slit - s.side * 1.4), p(slit + s.side * 1.4), 0.75, 0.75, "stone_dark", -3)
    # Duas lágrimas de sangue seco escorrendo da fenda.
    for sign in (1.0, -1.0):
        tear = s.head + s.forward * 4.4 + s.side * 1.1 * sign - s.spine * 0.5
        scene.capsule(p(tear), p(tear - s.spine * 1.9 - s.forward * 0.5), 0.5, 0.4, "crimson", 1, priority=True)
    scene.mark("head", p(s.head))
    brow = s.head + s.forward * 3.4 + s.spine * 1.9
    scene.capsule(p(brow - s.side * 1.8), p(brow + s.side * 1.8), 0.7, 0.7, "gold", 1, priority=True, metal=True)


def _halo(scene: Scene, s: Skeleton, p: Placer) -> None:
    """Auréola de ouro atrás da cabeça, com raios e três velas votivas acesas."""
    back = -s.forward
    center = s.head + back * 3.2 + s.spine * 1.8
    points = ring(scene, p, center, s.side, s.spine, 6.4, 0.6, "gold", 0, segments=12)
    for index in (1, 2, 3, 4, 5):
        out = unit(points[index] - center)
        scene.capsule(p(points[index]), p(points[index] + out * 2.4), 0.6, 0.15, "gold", 1, priority=True, metal=True)
    for index, height in ((2, 2.2), (3, 3.2), (4, 2.2)):
        foot = points[index]
        tip = foot + vec(0, 0, height)
        scene.capsule(p(foot), p(tip), 0.75, 0.65, "bone", 2, priority=True)
        scene.sphere(p(tip + vec(0, 0, 1.0)), 0.95, "fire", 2 if index == 3 else 1, emissive=True, priority=True)
        if index == 3:
            scene.mark("glow", p(tip + vec(0, 0, 1.0)))


def _arms(scene: Scene, s: Skeleton, p: Placer) -> None:
    for shoulder, elbow, hand in ((s.shoulder_l, s.elbow_l, s.hand_l), (s.shoulder_r, s.elbow_r, s.hand_r)):
        scene.capsule(p(shoulder), p(elbow), 2.2, 2.4, "ivory", 0)   # manga larga
        scene.sphere(p(elbow), 2.5, "gold", -1)                      # punho bordado
        scene.capsule(p(elbow), p(hand), 1.6, 1.4, "crimson", 0)     # faixas de sangue
        scene.sphere(p(elbow + (hand - elbow) * 0.55), 1.75, "bone", -2)
        scene.sphere(p(hand), 1.5, "skin", 0)
    # Ombreira de ferro com cravo no ombro que recebe o golpe.
    scene.sphere(p(s.shoulder_l + s.spine * 1.2 + s.side * 0.6), 2.9, "iron", 2, metal=True)
    scene.capsule(p(s.shoulder_l + s.spine * 2.8 + s.side * 0.8), p(s.shoulder_l + s.spine * 5.6 + s.side * 2.4), 1.1, 0.2, "silver", 0, priority=True, metal=True)
    scene.capsule(p(s.shoulder_l + s.side * 2.6 - s.spine * 1.0 - s.forward * 1.6), p(s.shoulder_l + s.side * 2.6 - s.spine * 1.0 + s.forward * 1.6),
                  0.9, 0.9, "gold", 0, priority=True, metal=True)


def _maul(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    w = s.weapon
    cross = unit(np.cross(w, s.spine) if abs(float(w @ s.spine)) < 0.95 else np.cross(w, s.forward))
    hand = s.hand_r
    scene.capsule(p(hand - w * 4.5), p(hand + w * 14.0), 0.9, 0.9, "wood", 0, priority=True)
    scene.sphere(p(hand - w * 5.0), 1.3, "gold", 0, priority=True, metal=True)
    scene.sphere(p(hand + w * 11.5), 1.3, "gold", -1, priority=True, metal=True)
    head = hand + w * 15.5
    # Cabeça de ferro com cintas de ouro, cravo no topo e sangue seco numa face.
    scene.capsule(p(head - cross * 3.2), p(head + cross * 3.2), 3.2, 3.2, "iron", 2, priority=True, metal=True)
    for sign in (1.0, -1.0):
        scene.sphere(p(head + cross * 3.6 * sign), 2.7, "gold", -1, priority=True, metal=True)
        scene.sphere(p(head + cross * 4.9 * sign), 1.7, "silver", -1, priority=True, metal=True)
    scene.capsule(p(head + w * 2.6), p(head + w * 6.8), 1.2, 0.2, "silver", 0, priority=True, metal=True)
    scene.sphere(p(head + cross * 5.6), 1.4, "crimson", 0, priority=True)
    # Turíbulo em brasa pendurado na cabeça do malho: balança um tempo depois do golpe.
    hang = head - cross * 3.4
    censer = hang - vec(0, 0, 4.2) + s.side * pose.swirl * 0.5 - s.forward * 0.3 * pose.sway
    scene.capsule(p(hang), p(censer + vec(0, 0, 1.2)), 0.4, 0.4, "iron", 3, priority=True, metal=True)
    scene.sphere(p(censer), 1.3, "fire", 0, emissive=True, priority=True)
    scene.sphere(p(censer + vec(0, 0, 1.4)), 0.9, "gold", -1, priority=True, metal=True)
    scene.mark("weapon_base", p(hand + w * 9.0))
    scene.mark("weapon_tip", p(head + w * 4.5))


def build_scene(animation: str, frame: int, place) -> Scene:
    """Monta o quadro com um posicionador qualquer (o retrato usa um próprio)."""
    style, two_handed = weapons.style_of(weapons.CHOSEN, True)
    pose = make_pose(animation, frame, two_handed=two_handed, style=style)
    scene = Scene()
    dress(scene, solve(pose, shoulder=SHOULDER), place, pose)
    return scene


def frame_scene(animation: str, frame: int, direction: int) -> Scene:
    return build_scene(animation, frame, Placer(direction))


def main(preview_dir=None, only=None):
    import sheet
    name = "penitent_" + weapons.CHOSEN if weapons.CHOSEN else "penitent"
    print("Penitente:")
    if preview_dir:
        return sheet.build("gen_penitent", preview_dir / f"{name}.png", preview_dir / f"{name}.json", only)
    return sheet.build("gen_penitent", ASSETS / "sprites" / "heroes" / f"{name}.png", ASSETS / "sprites" / "heroes" / f"{name}.json")


if __name__ == "__main__":
    import sys
    from pathlib import Path
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else None, sys.argv[2:] or None)
