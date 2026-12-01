"""Gera a folha de sprites da Penitente (assets/sprites/heroes/penitent.png).

Inquisidora no estilo chibi: cabeça grande, olhos grandes cor de âmbar com
duas lágrimas de sangue, meia-máscara de ferro sobre a boca, franja loura
saindo do capuz, capirote alto, auréola de ouro com velas votivas acesas,
hábito de marfim em sino com barra dourada, escapulário carmesim, capa de
marfim com forro carmesim e um malho de duas mãos maior que ela, com o
turíbulo em brasa pendurado.

As poses vêm de hero_poses.py (com as duas mãos no cabo); aqui só fica a roupa.
"""
from __future__ import annotations

import numpy as np

import anatomy
from common import ASSETS
from gear import cape, cloth, cloth_points, ring, tatters
from hero_poses import ANIMATIONS, FRAME_SIZE, PIVOT, SCALE, SHOULDER, make_pose  # noqa: F401 (lidos pelo sheet.py)
from rig import Placer, Pose, Skeleton, solve, unit, vec
from sdf import Scene
import weapons

UP = vec(0, 0, 1)

RIM_LIGHT = True
DRAMATIC = True
#: Enquadramento do retrato provisório (gen_portraits.py).
PORTRAIT = {"scale": 3.6, "offset": (0, -5), "tilt": 14.0}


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
    """Pernas curtas enfaixadas e os pés descalços, graúdos."""
    for sign, hip, knee, ankle, sole in ((1.0, s.hip_l, s.knee_l, s.ankle_l, s.foot_l), (-1.0, s.hip_r, s.knee_r, s.ankle_r, s.foot_r)):
        anatomy.chibi_leg(scene, p, hip, knee, ankle, sole, sign, "ivory", "fair", (-2, -1), thigh=1.6, boot=1.45, toe=2.0)
        scene.capsule(p(ankle + UP * 0.2), p(ankle + UP * 1.0), 1.5, 1.45, "crimson", 0)     # faixa no tornozelo


def _habit(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    """Hábito em sino: corpete de marfim, saia larga de barra dourada, escapulário carmesim e capa."""
    back = -s.forward
    anatomy.torso(scene, p, s, "ivory", 0, chest=1.5, waist=1.1, hips=1.6, depth=1.75, breath=pose.breath, belly_tone=-1)
    waist = s.pelvis + s.spine * 1.2
    length = max(float(waist[2]) - 1.6, 2.5)
    scene.capsule(p(waist), p(s.pelvis - s.spine * 2.2), 2.6, 3.5, "ivory", -1)
    for offset, scale, tone in ((-2.3, 0.92, 0), (0.0, 1.0, -1), (2.3, 0.85, 1)):
        top = waist + s.side * offset + back * 1.2
        line = cloth_points(top, back, s.side, length * scale, 0.6 + 0.8 * pose.sway, pose.swirl * 0.7 + offset * 0.4,
                            lift=0.8, ripple=0.5, phase=pose.flutter + offset, steps=3)
        cloth(scene, p, line, s.side, 2.0, 2.7, "ivory", tone, 0.95)
        scene.slab(p(line[-1] - s.side * 2.6), p(line[-1] + s.side * 2.6), p(UP), 0.5, 0.5, 0.6, "gold", 0, priority=True)
        tatters(scene, p, line[-1], back, s.side, 2.2, (1.2, 0.5) if offset else (0.6, 1.5), pose.sway, "crimson", 0)
    # Escapulário carmesim com o losango dourado no peito.
    front = cloth_points(s.chest + s.forward * 2.3 - s.spine * 1.2, back, s.side, float(s.chest[2]) - 3.4,
                         -0.9 + 0.5 * pose.sway, pose.swirl * 0.4, steps=3, ripple=0.3, phase=pose.flutter)
    cloth(scene, p, front, s.side, 1.3, 1.1, "crimson", 1, 0.6)
    scene.sphere(p(s.chest + s.forward * 2.9 - s.spine * 2.4), 0.8, "gold", 1, priority=True, metal=True)
    belt = s.pelvis + s.spine * 1.6
    scene.capsule(p(belt - s.side * 1.3), p(belt + s.side * 1.3), 2.3, 2.3, "gold", -1)
    top = s.chest + back * 2.3 - s.spine * 0.3
    cape(scene, p, top, back, s.side, max(float(top[2]) - 1.6, 4.0), 1.0 + pose.sway, pose.swirl, "ivory", "crimson",
         phase=pose.flutter, ripple=0.9, width=3.2, shade=-1)


def _hood(scene: Scene, s: Skeleton, p: Placer) -> None:
    """Rosto à mostra: olhos grandes cor de âmbar com as lágrimas de sangue,
    a meia-máscara de ferro tapando a boca, franja loura saindo do capuz e o
    capirote alto por cima."""
    f = anatomy.head_frame(s)
    r = anatomy.CHIBI_HEAD
    anatomy.chibi_head(scene, p, f)
    for sign in (1.0, -1.0):
        at = anatomy.anime_eye(scene, p, f, sign, iris="gold", stern=-0.15)
        scene.capsule(p(at - f.up * 1.5 + f.fwd * 0.5 + f.side * 0.5 * sign), p(at - f.up * 3.0 + f.fwd * 0.3 + f.side * 0.7 * sign),
                      0.3, 0.24, "crimson", 0, emissive=True, priority=True)
    # Meia-máscara de ferro sobre a boca, presa por uma tira.
    mask = f.toward(1.0, 0, -0.72, r * 0.82)
    scene.capsule(p(mask - f.side * 1.1), p(mask + f.side * 1.1), 1.25, 1.25, "iron", 4, priority=True, metal=True)
    for sign in (1.0, -1.0):
        scene.capsule(p(mask + f.fwd * 1.15 + f.side * 0.5 * sign + f.up * 0.3), p(mask + f.fwd * 1.15 + f.side * 0.5 * sign - f.up * 0.4),
                      0.2, 0.2, "stone_dark", -4, emissive=True, priority=True)
    # Capuz de marfim e a franja loura escapando dele.
    with scene.blended(0.45):
        scene.sphere(p(f.on(-1.4, 0, 0.9)), r + 0.6, "ivory", 0)
        scene.sphere(p(f.on(-0.8, 0, 1.8)), r + 0.2, "ivory", 1)
    for index, (side, length, lean) in enumerate(((-0.62, 3.0, -0.4), (-0.2, 2.2, 0.0), (0.25, 2.6, 0.2), (0.66, 3.2, 0.4))):
        root = f.toward(0.45, side, 0.95, r + 0.5)
        scene.capsule(p(root), p(f.toward(1.0, side + lean * 0.3, 0.9 - length * 0.17, r + 0.6)), 1.5, 0.3, "gold", 1 + index % 2, priority=True)
    for sign in (1.0, -1.0):   # as abas do capuz descendo até os ombros
        scene.capsule(p(f.on(0.3, (r - 0.4) * sign, 0.2)), p(f.on(0.9, (r - 1.2) * sign, -4.6)), 1.5, 0.9, "ivory", -1)
    # Capirote: o cone alto, levemente tombado para trás, com o filete de ouro na base.
    scene.capsule(p(f.on(-1.0, 0, 3.4)), p(f.on(-1.8, 0, 7.4)), 3.3, 1.9, "ivory", 0)
    scene.capsule(p(f.on(-1.8, 0, 7.4)), p(f.on(-3.6, 0, 12.4)), 1.9, 0.4, "ivory", 1)
    rim = [f.toward(np.cos(angle), np.sin(angle), 0.85, r + 0.95) for angle in np.radians((-70, -35, 0, 35, 70))]
    for start, end in zip(rim, rim[1:]):
        scene.capsule(p(start), p(end), 0.38, 0.38, "gold", 1, priority=True, metal=True)
    scene.mark("head", p(f.at))


def _halo(scene: Scene, s: Skeleton, p: Placer) -> None:
    """Auréola de ouro atrás da cabeça, com raios e três velas votivas acesas."""
    back = -s.forward
    center = s.head + back * 4.6 + s.spine * 1.6
    points = ring(scene, p, center, s.side, s.spine, 7.6, 0.6, "gold", 0, segments=12)
    for index in (1, 2, 3, 4, 5):
        out = unit(points[index] - center)
        scene.capsule(p(points[index]), p(points[index] + out * 2.4), 0.6, 0.15, "gold", 1, priority=True, metal=True)
    for index, height in ((2, 2.0), (3, 2.8), (4, 2.0)):
        foot = points[index]
        tip = foot + vec(0, 0, height)
        scene.capsule(p(foot), p(tip), 0.75, 0.65, "bone", 2, priority=True)
        scene.sphere(p(tip + vec(0, 0, 1.0)), 0.95, "fire", 2 if index == 3 else 1, emissive=True, priority=True)
        if index == 3:
            scene.mark("glow", p(tip + vec(0, 0, 1.0)))


def _arms(scene: Scene, s: Skeleton, p: Placer) -> None:
    """Mangas em sino com punho bordado, faixas de sangue no antebraço e as mãos nuas."""
    for sign, shoulder, elbow, hand in ((1.0, s.shoulder_l, s.elbow_l, s.hand_l), (-1.0, s.shoulder_r, s.elbow_r, s.hand_r)):
        forearm = unit(hand - elbow)
        wrist = anatomy.chibi_arm(scene, p, shoulder, elbow, hand, "ivory", "crimson", (0, 0), (1.45, 1.6, 1.15))
        scene.capsule(p(elbow - forearm * 0.4), p(elbow + forearm * 1.0), 1.6, 2.0, "ivory", -1)
        scene.capsule(p(elbow + forearm * 1.05), p(elbow + forearm * 1.25), 1.95, 1.95, "gold", 0)
        anatomy.mitt(scene, p, hand, forearm, "fair", 0, size=1.25, grip=s.weapon if anatomy.grips(s, hand, 16.0) else None)
    # Espaldar de ferro com cravo, no ombro que recebe o golpe.
    center = s.shoulder_l + s.side * 0.5 + s.spine * 0.5
    scene.sphere(p(center), 2.0, "iron", 3, metal=True)
    scene.capsule(p(center + s.spine * 1.4), p(center + s.spine * 3.6 + s.side * 1.6), 0.9, 0.15, "silver", 1, priority=True, metal=True)
    rim = center + s.side * 1.2 - s.spine * 1.2
    scene.capsule(p(rim - s.forward * 1.5), p(rim + s.forward * 1.5), 0.45, 0.45, "gold", 0, priority=True, metal=True)


def _maul(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    """Malho maior que ela: cabo comprido, cabeça de ferro com cintas de ouro, cravo e o turíbulo pendurado."""
    w = s.weapon
    cross = unit(np.cross(w, s.spine) if abs(float(w @ s.spine)) < 0.95 else np.cross(w, s.forward))
    hand = s.hand_r
    scene.capsule(p(hand - w * 3.6), p(hand + w * 10.5), 0.8, 0.8, "wood", 1, priority=True)
    scene.sphere(p(hand - w * 4.0), 1.1, "gold", 0, priority=True, metal=True)
    scene.sphere(p(hand + w * 8.6), 1.1, "gold", -1, priority=True, metal=True)
    head = hand + w * 12.0
    scene.capsule(p(head - cross * 2.8), p(head + cross * 2.8), 3.0, 3.0, "iron", 3, priority=True, metal=True)
    for sign in (1.0, -1.0):
        scene.sphere(p(head + cross * 3.2 * sign), 2.5, "gold", -1, priority=True, metal=True)
        scene.sphere(p(head + cross * 4.4 * sign), 1.6, "silver", -1, priority=True, metal=True)
    scene.capsule(p(head + w * 2.4), p(head + w * 5.6), 1.1, 0.2, "silver", 0, priority=True, metal=True)
    scene.sphere(p(head + cross * 5.0), 1.2, "crimson", 0, priority=True)
    # Turíbulo em brasa pendurado na cabeça do malho: balança um tempo depois do golpe.
    hang = head - cross * 3.0
    censer = hang - vec(0, 0, 3.4) + s.side * pose.swirl * 0.5 - s.forward * 0.3 * pose.sway
    scene.capsule(p(hang), p(censer + vec(0, 0, 1.0)), 0.35, 0.35, "iron", 3, priority=True, metal=True)
    scene.sphere(p(censer), 1.15, "fire", 0, emissive=True, priority=True)
    scene.sphere(p(censer + vec(0, 0, 1.2)), 0.8, "gold", -1, priority=True, metal=True)
    scene.mark("weapon_base", p(hand + w * 7.0))
    scene.mark("weapon_tip", p(head + w * 4.0))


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
