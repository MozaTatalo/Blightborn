"""Gera a folha de sprites do Andarilho (assets/sprites/heroes/wanderer.png).

Cavaleiro errante gótico: capuz de ponta caída, capa longa azul-noite com
forro carmesim e gola alta, cachecol vermelho de duas pontas (a cor que o
identifica), armadura de prata gasta com filetes de ouro, espada longa de
guarda dourada com runas de brasa na lâmina e a lanterna presa ao cinto.

As poses vêm de hero_poses.py; aqui só fica a roupa.
"""
from __future__ import annotations

import numpy as np

from common import ASSETS
from gear import cape, cloth, cloth_points
from hero_poses import ANIMATIONS, FRAME_SIZE, PIVOT, SCALE, SHOULDER, make_pose  # noqa: F401 (lidos pelo sheet.py)
from rig import Placer, Pose, Skeleton, solve, unit, vec
from sdf import Scene
import weapons

RIM_LIGHT = True
DRAMATIC = True
#: Enquadramento do retrato provisório (gen_portraits.py): zoom e desvio do
#: centro, em pixels, a partir da cabeça.
PORTRAIT = {"scale": 4.4, "offset": (0, 2)}


def dress(scene: Scene, s: Skeleton, place: Placer, pose: Pose) -> None:
    """Veste o esqueleto, de baixo para cima."""
    p = place
    back = -s.forward
    _legs(scene, s, p)
    _torso(scene, s, p, pose)
    _cloak(scene, s, p, pose)
    _hood(scene, s, p)
    _arms(scene, s, p)
    _lantern(scene, s, p)
    weapons.DRAW.get(weapons.CHOSEN, lambda *_: _sword(scene, s, p))(scene, s, p, pose)
    # Cachecol: volta no pescoço e duas pontas compridas ao vento.
    collar = s.neck - s.spine * 0.5
    scene.capsule(p(collar - s.side * 1.6), p(collar + s.side * 1.6), 3.4, 3.4, "crimson", 1)
    for offset, length, tone in ((1.8, 15.0, 2), (0.2, 11.0, 0)):
        knot = s.neck + back * 3.0 + s.side * offset
        tail = cloth_points(knot, back, s.side, length * 0.5, 2.4 + 1.6 * pose.sway, pose.swirl * 0.8 + offset,
                            steps=4, ripple=1.1, phase=pose.flutter + offset)
        cloth(scene, p, tail, s.spine, 1.3, 0.6, "crimson", tone, 0.55)


def _legs(scene: Scene, s: Skeleton, p: Placer) -> None:
    for hip, knee, foot in ((s.hip_l, s.knee_l, s.foot_l), (s.hip_r, s.knee_r, s.foot_r)):
        ankle = foot + vec(0, 0, 1.5)
        scene.capsule(p(hip), p(knee), 2.0, 1.75, "midnight", 0)
        scene.capsule(p(knee), p(ankle), 1.7, 1.55, "leather", -1)
        scene.capsule(p(ankle), p(foot + vec(0, 2.3, 1.1)), 1.65, 1.4, "leather", -2)
        # Caneleira de prata com joelheira dourada.
        scene.capsule(p(knee + vec(0, 1.0, -1.4)), p(ankle + vec(0, 0.9, 1.0)), 1.3, 1.1, "silver", -1, metal=True)
        scene.sphere(p(knee + vec(0, 1.1, 0.3)), 1.55, "gold", 0, metal=True)


def _torso(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    back = -s.forward
    scene.capsule(p(s.pelvis + s.spine * 1.0), p(s.chest), 3.4, 4.2, "midnight", 1)
    # Peitoral de prata com o emblema dourado e a gorjeira.
    scene.sphere(p(s.chest - s.spine * 1.6 + s.forward * 1.4), 3.5, "silver", -1, metal=True)
    scene.sphere(p(s.chest - s.spine * 1.2 + s.forward * 4.3), 1.1, "gold", 1, priority=True, metal=True)
    scene.capsule(p(s.chest + s.spine * 1.0 - s.side * 1.8 + s.forward * 1.2), p(s.chest + s.spine * 1.0 + s.side * 1.8 + s.forward * 1.2),
                  2.2, 2.2, "silver", -2, metal=True)
    belt = s.pelvis + s.spine * 2.2
    scene.capsule(p(belt - s.side * 1.7), p(belt + s.side * 1.7), 3.3, 3.3, "leather", -2)
    scene.sphere(p(belt + s.forward * 3.4), 1.1, "gold", 1, priority=True, metal=True)
    # Abas do casaco: dois panos azul-noite com barra dourada, abertos na frente.
    scene.capsule(p(s.pelvis + s.spine * 1.2), p(s.pelvis - s.spine * 2.4), 3.6, 3.9, "midnight", 0)
    for sign in (1.0, -1.0):
        top = s.pelvis + s.side * 2.6 * sign + s.forward * 1.6 - s.spine * 1.0
        line = cloth_points(top, back, s.side, 6.5, 0.4 * pose.sway - 0.6, pose.swirl * 0.5 + sign * 1.0, steps=3,
                            ripple=0.4, phase=pose.flutter + sign)
        cloth(scene, p, line, s.side, 2.0, 2.3, "midnight", 1, 0.7)
        scene.slab(p(line[-1] - s.side * 2.1), p(line[-1] + s.side * 2.1), p(vec(0, 0, 1)), 0.5, 0.5, 0.55, "gold", 0, priority=True)


def _cloak(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    back = -s.forward
    # Gola alta dos dois lados do pescoço e a capa caindo até os tornozelos.
    yoke = s.chest + s.spine * 0.6 + back * 1.2
    scene.capsule(p(yoke - s.side * 3.6), p(yoke + s.side * 3.6), 2.6, 2.6, "midnight", 0)
    for sign in (1.0, -1.0):
        base = s.neck + s.side * 2.6 * sign + back * 1.6 - s.spine * 0.6
        scene.slab(p(base), p(base + s.spine * 4.4 + s.side * 1.4 * sign + back * 0.8), p(s.forward), 1.7, 0.7, 0.6, "midnight", 2)
        scene.slab(p(base + s.forward * 0.7), p(base + s.spine * 3.8 + s.side * 1.2 * sign + back * 0.2), p(s.forward), 1.3, 0.5, 0.45, "crimson", 0)
    top = s.neck + back * 2.6 - s.spine * 0.5
    cape(scene, p, top, back, s.side, max(float(top[2]) - 1.4, 4.0), 1.2 + pose.sway, pose.swirl, "midnight", "crimson",
         phase=pose.flutter, ripple=1.0, width=4.0, shade=-1)


def _hood(scene: Scene, s: Skeleton, p: Placer) -> None:
    back = -s.forward
    scene.sphere(p(s.head), 3.7, "midnight", 0)
    scene.sphere(p(s.head + back * 1.6 + s.spine * 0.9), 3.1, "midnight", -1)
    scene.capsule(p(s.head + s.spine * 2.5 + back * 1.4), p(s.head + s.spine * 4.6 + back * 5.0), 1.9, 0.5, "midnight", 1)
    # O rosto fica na sombra da aba: só aparecem o queixo, a barba grisalha
    # e o olho esquerdo, cego e branco, cortado por uma cicatriz.
    scene.sphere(p(s.head + s.forward * 1.8 - s.spine * 1.0), 2.5, "skin", -1)
    scene.sphere(p(s.head + s.forward * 2.3 - s.spine * 2.6), 1.9, "silver", 0)
    scene.sphere(p(s.head + s.forward * 3.9 + s.side * 1.1 - s.spine * 0.2), 0.6, "silver", 3, emissive=True, priority=True)
    scene.mark("head", p(s.head))
    brim = s.head + s.forward * 2.4 + s.spine * 2.0
    scene.capsule(p(brim - s.side * 1.8), p(brim + s.side * 1.8), 1.6, 1.6, "midnight", -1)


def _arms(scene: Scene, s: Skeleton, p: Placer) -> None:
    for shoulder, elbow, hand in ((s.shoulder_l, s.elbow_l, s.hand_l), (s.shoulder_r, s.elbow_r, s.hand_r)):
        scene.capsule(p(shoulder), p(elbow), 1.9, 1.65, "midnight", 0)
        scene.capsule(p(elbow), p(hand), 1.45, 1.3, "leather", -1)
        # Manopla de prata com punho dourado.
        scene.capsule(p(elbow + (hand - elbow) * 0.3), p(elbow + (hand - elbow) * 0.8), 1.75, 1.6, "silver", 0, metal=True)
        scene.sphere(p(elbow + (hand - elbow) * 0.28), 1.8, "gold", -1, metal=True)
        scene.sphere(p(hand), 1.5, "silver", -2, metal=True)
    # Ombreiras de duas chapas com filete dourado: grande no braço esquerdo, menor no da espada.
    for shoulder, sign, size in ((s.shoulder_l, 1.0, 1.0), (s.shoulder_r, -1.0, 0.78)):
        scene.sphere(p(shoulder + s.spine * 1.1 + s.side * 0.5 * sign), 3.3 * size, "silver", 0, metal=True)
        scene.sphere(p(shoulder + s.side * 2.2 * sign - s.spine * 1.4), 2.5 * size, "silver", -1, metal=True)
        rim = shoulder + s.side * 2.6 * sign - s.spine * 2.6
        scene.capsule(p(rim - s.forward * 1.9 * size), p(rim + s.forward * 1.9 * size), 1.0 * size, 1.0 * size, "gold", 0, priority=True, metal=True)
    scene.capsule(p(s.shoulder_l + s.spine * 2.6 + s.side * 0.6), p(s.shoulder_l + s.spine * 5.4 + s.side * 2.2), 1.2, 0.2, "silver", 1, priority=True, metal=True)


def _lantern(scene: Scene, s: Skeleton, p: Placer) -> None:
    at = s.pelvis + s.side * 4.4 + s.forward * 1.2 + s.spine * 0.2
    scene.sphere(p(at), 1.5, "fire", 1, emissive=True, priority=True)
    scene.sphere(p(at + vec(0, 0, 1.6)), 1.0, "gold", -1, priority=True, metal=True)
    scene.sphere(p(at - vec(0, 0, 1.5)), 0.8, "iron", 1, priority=True)
    scene.mark("glow", p(at))


def _sword(scene: Scene, s: Skeleton, p: Placer) -> None:
    w = s.weapon
    guard = unit(np.cross(w, s.spine) if abs(float(w @ s.spine)) < 0.95 else np.cross(w, s.forward))
    hand = s.hand_r
    scene.capsule(p(hand - w * 2.2), p(hand + w * 2.0), 0.85, 0.85, "leather", -1)
    scene.sphere(p(hand - w * 2.9), 1.2, "crimson", 2, priority=True)      # pomo de granada
    # Guarda dourada com as pontas viradas para a lâmina.
    for sign in (1.0, -1.0):
        scene.capsule(p(hand + w * 2.4), p(hand + w * 3.4 + guard * 3.4 * sign), 0.95, 0.6, "gold", 0, priority=True, metal=True)
    scene.slab(p(hand + w * 2.8), p(hand + w * 20.5), p(guard), 1.4, 1.0, 0.4, "silver", 1, priority=True, metal=True)
    scene.slab(p(hand + w * 20.5), p(hand + w * 23.5), p(guard), 1.0, 0.1, 0.4, "silver", 2, priority=True, metal=True)
    # Runas de brasa ao longo da lâmina: a espada foi temperada na pira da vila.
    for at in (4.2, 7.6, 11.0):
        scene.sphere(p(hand + w * at), 0.7, "fire", 0, emissive=True, priority=True)
    scene.mark("weapon_base", p(hand + w * 3.0))
    scene.mark("weapon_tip", p(hand + w * 23.5))


def build_scene(animation: str, frame: int, place) -> Scene:
    """Monta o quadro com um posicionador qualquer (o retrato usa um próprio)."""
    style, two_handed = weapons.style_of(weapons.CHOSEN, False)
    pose = make_pose(animation, frame, two_handed=two_handed, style=style)
    scene = Scene()
    dress(scene, solve(pose, shoulder=SHOULDER), place, pose)
    return scene


def frame_scene(animation: str, frame: int, direction: int) -> Scene:
    return build_scene(animation, frame, Placer(direction))


def main(preview_dir=None, only=None):
    import sheet
    name = "wanderer_" + weapons.CHOSEN if weapons.CHOSEN else "wanderer"
    print("Andarilho:")
    if preview_dir:
        return sheet.build("gen_hero", preview_dir / f"{name}.png", preview_dir / f"{name}.json", only)
    return sheet.build("gen_hero", ASSETS / "sprites" / "heroes" / f"{name}.png", ASSETS / "sprites" / "heroes" / f"{name}.json")


if __name__ == "__main__":
    import sys
    from pathlib import Path
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else None, sys.argv[2:] or None)
