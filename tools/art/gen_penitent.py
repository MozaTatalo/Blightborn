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
    """Pernas enfaixadas e pés descalços, com calcanhar e dedos."""
    for sign, hip, knee, ankle, sole in ((1.0, s.hip_l, s.knee_l, s.ankle_l, s.foot_l), (-1.0, s.hip_r, s.knee_r, s.ankle_r, s.foot_r)):
        anatomy.leg(scene, p, hip, knee, ankle, "ivory", "rags", (-2, 0), thigh=(2.1, 1.5), shin=(1.3, 0.85), calf=1.4, cap=0.9,
                    cap_material="rags", cap_tone=1)
        toe = anatomy.foot(scene, p, ankle, sole, sign, "skin", -1, length=2.9, width=0.95, pointed=0.9)
        scene.capsule(p(toe - UP * 0.15 - s.side * 0.6), p(toe - UP * 0.15 + s.side * 0.6), 0.4, 0.4, "skin", 1, priority=True)


def _habit(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    back = -s.forward
    anatomy.torso(scene, p, s, "ivory", -1, chest=2.2, waist=1.5, hips=2.0, depth=2.1, breath=pose.breath, belly_tone=-2)
    waist = s.pelvis + s.spine * 1.0
    length = max(float(waist[2]) - 1.4, 3.0)
    scene.slab(p(waist), p(s.pelvis - s.spine * 3.0), p(s.side), 2.0, 2.4, 2.1, "ivory", -2)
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
    # Murça sobre os ombros (segue o trapézio) e a capa de marfim com forro carmesim.
    anatomy.yoke(scene, p, s, "ivory", 0, radius=2.0, neck=1.2, neck_material="skin", neck_tone=-2, breath=pose.breath)
    top = s.neck + back * 2.8 - s.spine * 1.0
    cape(scene, p, top, back, s.side, max(float(top[2]) - 2.4, 4.0), 1.0 + pose.sway, pose.swirl, "ivory", "crimson",
         phase=pose.flutter, ripple=0.9, width=3.8, shade=-1)


def _hood(scene: Scene, s: Skeleton, p: Placer) -> None:
    """Rosto à mostra dentro do capuz: olhos abertos com o branco e a pupila,
    sobrancelhas, lágrimas de sangue, e a meia-máscara de ferro tapando nariz
    e boca, com a fresta de respirar. Por cima, o capirote."""
    f = anatomy.head_frame(s)
    back = -f.fwd
    anatomy.skull(scene, p, f, "skin", 0)
    for sign in (1.0, -1.0):
        at = anatomy.eye(scene, p, f, sign, white="ivory", white_tone=2, iris="stone_dark", iris_tone=-4, brow="rags", brow_tone=-2, size=1.2, height=0.25)
        # Lágrima de sangue seco escorrendo do olho até a máscara.
        scene.capsule(p(at - f.up * 0.75 + f.fwd * 0.2 + f.side * 0.5 * sign), p(at - f.up * 1.7 + f.fwd * 0.4 + f.side * 0.75 * sign),
                      0.24, 0.2, "crimson", 0, emissive=True, priority=True)
    # Meia-máscara de ferro: do nariz ao queixo, presa por uma tira.
    with scene.blended(0.4):
        scene.capsule(p(f.on(1.25, 0, -1.75)), p(f.on(1.5, 0, -2.5)), 1.75, 1.4, "iron", 3, metal=True)
        scene.capsule(p(f.on(2.3, 0, -1.4)), p(f.on(3.0, 0, -1.8)), 0.9, 0.55, "iron", 4, metal=True)
    for sign in (1.0, -1.0):
        slot = f.on(2.85, 0.8 * sign, -2.2)
        scene.capsule(p(slot + f.up * 0.3), p(slot - f.up * 0.35), 0.24, 0.24, "stone_dark", -4, emissive=True, priority=True)
    # Capuz: fecha o crânio por trás e desce pelos lados do rosto até os ombros.
    scene.sphere(p(f.on(-0.9, 0, 0.9)), 3.35, "ivory", 0)
    for sign in (1.0, -1.0):
        scene.capsule(p(f.on(0.5, 2.5 * sign, 0.6)), p(f.on(0.9, 2.2 * sign, -3.0)), 1.15, 0.9, "ivory", -1)
    # Capirote: o cone alto, levemente tombado para trás.
    scene.capsule(p(f.on(-0.7, 0, 2.2)), p(f.on(-1.4, 0, 6.5)), 2.9, 1.8, "ivory", 0)
    scene.capsule(p(f.on(-1.4, 0, 6.5)), p(f.on(-3.2, 0, 12.0)), 1.8, 0.4, "ivory", 1)
    scene.mark("head", p(f.at))
    # Filete de ouro na borda do capuz, sobre a testa.
    brow = f.on(2.15, 0, 2.0)
    scene.capsule(p(brow - f.side * 2.0 - f.fwd * 0.7), p(brow), 0.5, 0.5, "gold", 1, priority=True, metal=True)
    scene.capsule(p(brow), p(brow + f.side * 2.0 - f.fwd * 0.7), 0.5, 0.5, "gold", 1, priority=True, metal=True)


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
    """Mangas largas até o cotovelo, antebraços enfaixados de sangue e mãos
    nuas: fechadas no cabo quando o seguram, soltas quando não."""
    for sign, shoulder, elbow, hand in ((1.0, s.shoulder_l, s.elbow_l, s.hand_l), (-1.0, s.shoulder_r, s.elbow_r, s.hand_r)):
        forearm = unit(hand - elbow)
        wrist = anatomy.arm(scene, p, shoulder, elbow, hand, "ivory", "crimson", (0, 0), upper_r=(1.75, 1.9), lower_r=(1.25, 0.9),
                            cap=1.85)
        # Boca da manga, em sino, com o punho bordado a ouro.
        scene.capsule(p(elbow - forearm * 0.3), p(elbow + forearm * 1.7), 1.9, 2.25, "ivory", -1)
        scene.capsule(p(elbow + forearm * 1.75), p(elbow + forearm * 1.95), 2.2, 2.2, "gold", -1)
        scene.capsule(p(wrist - forearm * 1.6), p(wrist - forearm * 1.1), 1.2, 1.15, "bone", -2)   # faixa limpa no meio das de sangue
        if anatomy.grips(s, hand, 16.0):
            anatomy.fist(scene, p, hand, s.weapon, forearm, "skin", 0, size=1.0)
        else:
            anatomy.open_hand(scene, p, wrist, forearm, s, sign, "skin", 0, size=1.0, curl=0.6)
    # Espaldar de ferro em duas lâminas, com cravo, no ombro que recebe o golpe.
    out = s.side
    for index, tone in enumerate((3, 2)):
        center = s.shoulder_l + s.spine * (1.5 - 1.3 * index) + out * (0.4 + 1.1 * index)
        slope = unit(out * 0.75 - s.spine * (0.35 + 0.3 * index))
        scene.slab(p(center - s.forward * 1.7), p(center + s.forward * 1.7), p(slope), 1.2, 1.2, 0.75, "iron", tone, metal=True)
    scene.capsule(p(s.shoulder_l + s.spine * 2.4 + s.side * 0.8), p(s.shoulder_l + s.spine * 5.2 + s.side * 2.4), 1.0, 0.2, "silver", 0, priority=True, metal=True)
    rim = s.shoulder_l + out * 2.6 - s.spine * 1.0
    scene.capsule(p(rim - s.forward * 1.9), p(rim + s.forward * 1.9), 0.45, 0.45, "gold", 0, priority=True, metal=True)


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
