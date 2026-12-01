"""Gera a folha de sprites do Andarilho (assets/sprites/heroes/wanderer.png).

Capuz de ponta caída, capa longa em farrapos, cachecol vermelho de duas pontas
(a cor que o identifica), ombreira e braçais de aço, espada longa de lâmina
larga com uma brasa no ricasso e a lanterna presa ao cinto.

As poses vêm de hero_poses.py; aqui só fica a roupa.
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
    back = -s.forward
    _legs(scene, s, p)
    _torso(scene, s, p)
    _cloak(scene, s, p, pose)
    _hood(scene, s, p)
    _arms(scene, s, p)
    _lantern(scene, s, p)
    _sword(scene, s, p)
    # Cachecol: volta no pescoço e duas pontas ao vento.
    collar = s.neck - s.spine * 0.5
    scene.capsule(p(collar - s.side * 1.6), p(collar + s.side * 1.6), 3.5, 3.5, "scarf", 0)
    for offset, length, tone in ((1.8, 13.0, 1), (0.2, 9.0, -1)):
        knot = s.neck + back * 3.0 + s.side * offset
        tail = cloth_points(knot, back, s.side, length * 0.55, 2.0 + 1.5 * pose.sway, pose.swirl * 0.8 + offset, steps=3)
        cloth(scene, p, tail, s.spine, 1.3, 0.6, "scarf", tone, 0.55)


def _legs(scene: Scene, s: Skeleton, p: Placer) -> None:
    for hip, knee, foot in ((s.hip_l, s.knee_l, s.foot_l), (s.hip_r, s.knee_r, s.foot_r)):
        ankle = foot + vec(0, 0, 1.5)
        scene.capsule(p(hip), p(knee), 2.1, 1.9, "rags", 1)
        scene.capsule(p(knee), p(ankle), 1.8, 1.7, "leather", -1)
        scene.capsule(p(ankle), p(foot + vec(0, 2.2, 1.1)), 1.7, 1.5, "leather", -2)
        # Joelheira e caneleira de aço.
        scene.sphere(p(knee + vec(0, 1.0, 0.2)), 1.6, "steel", -1, metal=True)
        scene.capsule(p(knee + vec(0, 1.0, -1.6)), p(ankle + vec(0, 0.9, 1.0)), 1.25, 1.1, "steel", -2, metal=True)


def _torso(scene: Scene, s: Skeleton, p: Placer) -> None:
    back = -s.forward
    scene.capsule(p(s.pelvis + s.spine * 1.0), p(s.chest), 3.6, 4.3, "leather", 1)
    # Peitoral escuro por cima do gibão e a correia atravessada.
    scene.sphere(p(s.chest - s.spine * 1.6 + s.forward * 1.5), 3.3, "iron", 2, metal=True)
    scene.capsule(p(s.chest - s.side * 3.0 + s.forward * 3.5), p(s.pelvis + s.spine * 3.2 + s.side * 2.8 + s.forward * 3.3),
                  0.9, 0.9, "leather", 3)
    belt = s.pelvis + s.spine * 2.2
    scene.capsule(p(belt - s.side * 1.7), p(belt + s.side * 1.7), 3.4, 3.4, "leather", -2)
    scene.sphere(p(belt + s.forward * 3.4), 1.0, "steel", 1, priority=True, metal=True)
    scene.sphere(p(belt - s.side * 3.4 + s.forward * 1.4 - s.spine * 0.8), 1.5, "leather", 1)  # bolsa
    # Saiote do casaco.
    scene.capsule(p(s.pelvis + s.spine * 1.2), p(s.pelvis - s.spine * 3.8 + back * 0.4), 3.8, 4.5, "cloak", 1)


def _cloak(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    back = -s.forward
    # Gola larga nos ombros e a capa caindo até os tornozelos.
    yoke = s.chest + s.spine * 0.6 + back * 1.2
    scene.capsule(p(yoke - s.side * 3.6), p(yoke + s.side * 3.6), 2.6, 2.6, "cloak", 1)
    top = s.neck + back * 2.6 - s.spine * 0.5
    length = max(float(top[2]) - 1.6, 4.0)
    # Três panos lado a lado, com comprimentos e tons diferentes: dobras e barra rasgada.
    for offset, scale, tone, lift in ((-3.3, 0.9, 0, 1.2), (0.0, 1.0, -1, 2.0), (3.3, 0.82, 1, 1.2)):
        line = cloth_points(top + s.side * offset * 0.75, back, s.side, length * scale, 1.2 + pose.sway,
                            pose.swirl + offset * 0.45, lift=lift)
        cloth(scene, p, line, s.side, 2.1, 3.0, "cloak", tone, 0.95)
        tatters(scene, p, line[-1], back, s.side, 2.8, (2.4, 0.8) if offset else (1.0, 2.8), pose.sway, "cloak", tone - 1)


def _hood(scene: Scene, s: Skeleton, p: Placer) -> None:
    back = -s.forward
    scene.sphere(p(s.head), 3.9, "cloak", 1)
    scene.sphere(p(s.head + back * 1.6 + s.spine * 0.9), 3.3, "cloak", 0)
    scene.capsule(p(s.head + s.spine * 2.6 + back * 1.4), p(s.head + s.spine * 4.4 + back * 4.6), 2.0, 0.6, "cloak", 1)
    # O rosto fica na sombra da aba: só o queixo aparece.
    scene.sphere(p(s.head + s.forward * 1.9 - s.spine * 1.0), 2.7, "skin", -1)
    brim = s.head + s.forward * 2.5 + s.spine * 2.1
    scene.capsule(p(brim - s.side * 1.9), p(brim + s.side * 1.9), 1.7, 1.7, "cloak", -1)


def _arms(scene: Scene, s: Skeleton, p: Placer) -> None:
    for shoulder, elbow, hand in ((s.shoulder_l, s.elbow_l, s.hand_l), (s.shoulder_r, s.elbow_r, s.hand_r)):
        scene.capsule(p(shoulder), p(elbow), 1.95, 1.7, "leather", 0)
        scene.capsule(p(elbow), p(hand), 1.5, 1.35, "leather", -1)
        scene.capsule(p(elbow + (hand - elbow) * 0.3), p(elbow + (hand - elbow) * 0.85), 1.75, 1.6, "steel", -1, metal=True)
        scene.sphere(p(hand), 1.5, "leather", -2)
    # Ombreira de duas chapas no braço do escudo; couro no braço da espada.
    scene.sphere(p(s.shoulder_l + s.spine * 1.0 + s.side * 0.5), 3.1, "steel", 0, metal=True)
    scene.sphere(p(s.shoulder_l + s.side * 1.9 - s.spine * 1.3), 2.4, "steel", -1, metal=True)
    scene.sphere(p(s.shoulder_r + s.spine * 0.6 - s.side * 0.3), 2.5, "leather", 2)


def _lantern(scene: Scene, s: Skeleton, p: Placer) -> None:
    at = s.pelvis + s.side * 4.4 + s.forward * 1.2 + s.spine * 0.2
    scene.sphere(p(at), 1.4, "fire", 1, emissive=True, priority=True)
    scene.sphere(p(at + vec(0, 0, 1.5)), 1.0, "iron", 2, priority=True)
    scene.sphere(p(at - vec(0, 0, 1.4)), 0.8, "iron", 1, priority=True)
    scene.mark("glow", p(at))


def _sword(scene: Scene, s: Skeleton, p: Placer) -> None:
    w = s.weapon
    guard = unit(np.cross(w, s.spine) if abs(float(w @ s.spine)) < 0.95 else np.cross(w, s.forward))
    hand = s.hand_r
    scene.capsule(p(hand - w * 2.0), p(hand + w * 2.0), 0.85, 0.85, "leather", -1)
    scene.sphere(p(hand - w * 2.6), 1.1, "steel", 0, priority=True, metal=True)
    scene.capsule(p(hand + w * 2.4 - guard * 2.9), p(hand + w * 2.4 + guard * 2.9), 0.85, 0.7, "steel", -1, priority=True, metal=True)
    scene.slab(p(hand + w * 2.8), p(hand + w * 18.0), p(guard), 1.25, 0.95, 0.4, "steel", 1, priority=True, metal=True)
    scene.slab(p(hand + w * 18.0), p(hand + w * 20.5), p(guard), 0.95, 0.1, 0.4, "steel", 2, priority=True, metal=True)
    # Brasa no ricasso: a espada foi temperada na pira da vila.
    scene.sphere(p(hand + w * 3.9), 0.8, "fire", 0, emissive=True, priority=True)
    scene.mark("weapon_base", p(hand + w * 3.0))
    scene.mark("weapon_tip", p(hand + w * 20.5))


def frame_scene(animation: str, frame: int, direction: int) -> Scene:
    pose = make_pose(animation, frame)
    scene = Scene()
    dress(scene, solve(pose, shoulder=SHOULDER), Placer(direction), pose)
    return scene


def main(preview_dir=None, only=None):
    import sheet
    print("Andarilho:")
    if preview_dir:
        return sheet.build("gen_hero", preview_dir / "wanderer.png", preview_dir / "wanderer.json", only)
    return sheet.build("gen_hero", ASSETS / "sprites" / "heroes" / "wanderer.png", ASSETS / "sprites" / "heroes" / "wanderer.json")


if __name__ == "__main__":
    import sys
    from pathlib import Path
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else None, sys.argv[2:] or None)
