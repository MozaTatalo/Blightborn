"""Gera a folha de sprites do Andarilho (assets/sprites/heroes/wanderer.png).

Cavaleiro errante no estilo chibi: cabeça grande, olhos grandes (o esquerdo
cego e branco, cortado pela cicatriz), cabelo cinza espetado, diadema de ouro
com asas, cachecol carmesim de duas pontas (a cor que o identifica), couraça
de prata ornamentada de ouro, espaldares redondos, manoplas e botas graúdas,
capa azul-noite com forro carmesim, espadão com o miolo em brasa e a lanterna
presa ao cinto.

O corpo vem de anatomy.py e as poses de hero_poses.py; aqui só fica a roupa.
"""
from __future__ import annotations

import numpy as np

import anatomy
from common import ASSETS
from gear import cape, cloth, cloth_points
from hero_poses import ANIMATIONS, FRAME_SIZE, PIVOT, SCALE, SHOULDER, make_pose  # noqa: F401 (lidos pelo sheet.py)
from rig import Placer, Pose, Skeleton, solve, unit, vec
from sdf import Scene
import weapons

UP = vec(0, 0, 1)

RIM_LIGHT = True
DRAMATIC = True
#: Enquadramento do retrato provisório (gen_portraits.py): zoom e desvio do
#: centro, em pixels, a partir da cabeça.
PORTRAIT = {"scale": 4.6, "offset": (0, 0), "tilt": 14.0}


def dress(scene: Scene, s: Skeleton, place: Placer, pose: Pose) -> None:
    """Veste o esqueleto, de baixo para cima."""
    p = place
    back = -s.forward
    _legs(scene, s, p)
    _torso(scene, s, p, pose)
    _cloak(scene, s, p, pose)
    _helm(scene, s, p, pose)
    _arms(scene, s, p)
    _lantern(scene, s, p)
    weapons.DRAW.get(weapons.CHOSEN, lambda *_: _sword(scene, s, p))(scene, s, p, pose)
    # Cachecol: volta no pescoço e duas pontas compridas ao vento.
    collar = s.neck - s.spine * 0.5
    scene.capsule(p(collar - s.side * 1.6 - s.spine * 0.5 + s.forward * 0.6), p(collar + s.side * 1.6 - s.spine * 0.5 + s.forward * 0.6), 2.3, 2.3, "crimson", 1)
    for offset, length, tone in ((1.4, 12.0, 2), (0.0, 9.0, 0)):
        knot = s.neck + back * 2.6 + s.side * offset - s.spine * 0.6
        tail = cloth_points(knot, back, s.side, length * 0.5, 2.4 + 1.6 * pose.sway, pose.swirl * 0.8 + offset,
                            steps=4, ripple=1.1, phase=pose.flutter + offset)
        cloth(scene, p, tail, s.spine, 1.3, 0.6, "crimson", tone, 0.55)

def _legs(scene: Scene, s: Skeleton, p: Placer) -> None:
    """Pernas curtas: coxa de malha escura e botas de placas graúdas, com joelheira e bico de ouro."""
    for sign, hip, knee, ankle, sole in ((1.0, s.hip_l, s.knee_l, s.ankle_l, s.foot_l), (-1.0, s.hip_r, s.knee_r, s.ankle_r, s.foot_r)):
        toe = anatomy.chibi_leg(scene, p, hip, knee, ankle, sole, sign, "iron", "midnight", (2, 1), thigh=1.6, boot=1.8,
                                metal=(False, True))
        scene.sphere(p(knee + vec(0, 1.0, 0.1)), 1.25, "gold", 0, metal=True)                       # joelheira
        scene.capsule(p(knee + vec(-1.3, 0.5, -0.9)), p(knee + vec(1.3, 0.5, -0.9)), 0.45, 0.45, "gold", 1, priority=True, metal=True)
        scene.sphere(p(toe + vec(0, 0.5, -0.2)), 0.8, "gold", 0, priority=True, metal=True)


def _torso(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    """Couraça ornamentada: peitoral de prata com filetes de ouro e granada, cinto e saiote carmesim."""
    back = -s.forward
    anatomy.torso(scene, p, s, "midnight", 1, chest=1.5, waist=1.1, hips=1.5, depth=1.75, breath=pose.breath, metal=True,
                  belly="iron", belly_tone=2)
    front = s.forward * (2.05 + 0.2 * pose.breath)
    for sign in (1.0, -1.0):   # filetes de ouro em "V" no peitoral
        scene.capsule(p(s.chest - s.spine * 0.3 + s.side * 1.9 * sign + front * 0.8), p(s.chest - s.spine * 2.6 + front), 0.4, 0.4,
                      "gold", 1, priority=True, metal=True)
    scene.sphere(p(s.chest - s.spine * 1.3 + front * 1.08), 0.75, "ember", 1, emissive=True, priority=True)
    belt = s.pelvis + s.spine * 1.5
    scene.slab(p(belt - s.spine * 0.35), p(belt + s.spine * 0.35), p(s.side), 1.5, 1.5, 1.75, "leather", -1)
    scene.sphere(p(belt + s.forward * 1.9), 0.85, "gold", 1, priority=True, metal=True)
    # Saiote: pano carmesim na frente, abas azul-noite com barra de ouro dos lados.
    apron = cloth_points(s.pelvis + s.forward * 1.7 + s.spine * 0.9, back, s.side, 4.2, -0.6 + 0.4 * pose.sway, pose.swirl * 0.4, steps=3,
                         ripple=0.3, phase=pose.flutter)
    cloth(scene, p, apron, s.side, 1.2, 0.9, "crimson", 1, 0.55)
    scene.slab(p(apron[-1] - s.side * 0.9), p(apron[-1] + s.side * 0.9), p(UP), 0.4, 0.4, 0.5, "gold", 0, priority=True)
    for sign in (1.0, -1.0):
        top = s.pelvis + s.side * 1.9 * sign + back * 0.4 + s.spine * 0.6
        line = cloth_points(top, back, s.side, 4.4, 0.4 * pose.sway - 0.2, pose.swirl * 0.5 + sign * 1.0, steps=3,
                            ripple=0.4, phase=pose.flutter + sign)
        cloth(scene, p, line, s.side, 1.6, 2.0, "midnight", 1, 0.65)
        scene.slab(p(line[-1] - s.side * 1.9), p(line[-1] + s.side * 1.9), p(UP), 0.45, 0.45, 0.5, "gold", -1, priority=True)


def _cloak(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    back = -s.forward
    top = s.chest + back * 2.2 - s.spine * 0.2
    cape(scene, p, top, back, s.side, max(float(top[2]) - 1.2, 4.0), 1.2 + pose.sway, pose.swirl, "midnight", "crimson",
         phase=pose.flutter, ripple=0.9, width=3.3, shade=-1)


def _helm(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    """A cabeça: rosto à mostra com os olhos grandes (o esquerdo é cego,
    branco, cortado pela cicatriz), cabelo cinza espetado para trás e o
    diadema de ouro com a granada, no lugar do elmo."""
    f = anatomy.head_frame(s)
    r = anatomy.CHIBI_HEAD
    anatomy.chibi_head(scene, p, f)
    anatomy.anime_eye(scene, p, f, -1.0, iris="teal", stern=0.35)
    blind = anatomy.anime_eye(scene, p, f, 1.0, iris="ash", stern=0.35)
    scene.capsule(p(blind + f.up * 2.3 + f.fwd * 0.5 - f.side * 0.5), p(blind - f.up * 1.9 + f.fwd * 0.5 + f.side * 0.5), 0.28, 0.24,
                  "crimson", -1, emissive=True, priority=True)
    anatomy.chibi_mouth(scene, p, f, width=0.45)
    anatomy.hair(scene, p, f, "ash", tone=0,
                 bangs=((-0.7, 3.4, -0.4), (-0.25, 2.2, -0.15), (0.15, 2.8, 0.25), (0.62, 3.6, 0.45)),
                 spikes=((-1.0, -0.15, 0.25, 3.4), (1.0, -0.1, 0.25, 3.6), (-0.75, 0.6, 0.55, 4.0), (0.7, 0.7, 0.55, 3.8),
                         (0.0, 1.0, 0.45, 3.6), (-0.4, 0.15, 1.0, 4.6), (0.45, 0.2, 1.0, 5.0), (0.0, -0.5, 1.0, 5.4)))
    # Diadema: aro fino de ouro na testa, com a granada no meio.
    band = [f.toward(np.cos(angle), np.sin(angle), 0.8, r + 0.9) for angle in np.radians((-70, -35, 0, 35, 70))]
    for start, end in zip(band, band[1:]):
        scene.capsule(p(start), p(end), 0.3, 0.3, "gold", 1, priority=True, metal=True)
    scene.sphere(p(band[2] + f.fwd * 0.3), 0.6, "ember", 1, emissive=True, priority=True)
    scene.mark("head", p(f.at))


def _arms(scene: Scene, s: Skeleton, p: Placer) -> None:
    """Braços curtos com manoplas graúdas e espaldares redondos de borda dourada."""
    for sign, shoulder, elbow, hand in ((1.0, s.shoulder_l, s.elbow_l, s.hand_l), (-1.0, s.shoulder_r, s.elbow_r, s.hand_r)):
        forearm = unit(hand - elbow)
        wrist = anatomy.chibi_arm(scene, p, shoulder, elbow, hand, "iron", "midnight", (2, 1), (1.3, 1.25, 1.55), metal=(False, True))
        scene.capsule(p(elbow + forearm * 0.5), p(elbow + forearm * 0.8), 1.55, 1.55, "gold", 0, metal=True)   # punho da manopla
        anatomy.mitt(scene, p, hand, forearm, "midnight", 2, size=1.35, grip=s.weapon if anatomy.grips(s, hand) else None, metal=True)
    for sign, shoulder, size in ((1.0, s.shoulder_l, 1.0), (-1.0, s.shoulder_r, 0.88)):
        out = s.side * sign
        center = shoulder + out * 0.5 + s.spine * 0.5
        scene.sphere(p(center), 2.15 * size, "midnight", 1, metal=True)
        rim = center + out * 1.2 * size - s.spine * 1.3 * size
        scene.capsule(p(rim - s.forward * 1.6 * size), p(rim + s.forward * 1.6 * size), 0.5, 0.5, "gold", 0, priority=True, metal=True)
        scene.capsule(p(center + s.spine * 1.5 * size), p(center + s.spine * 3.4 * size + out * 1.6 * size), 0.8 * size, 0.15, "gold", 1,
                      priority=True, metal=True)


def _lantern(scene: Scene, s: Skeleton, p: Placer) -> None:
    at = s.pelvis + s.side * 2.9 + s.forward * 1.2 - s.spine * 0.9
    scene.sphere(p(at), 1.25, "fire", 1, emissive=True, priority=True)
    scene.sphere(p(at + vec(0, 0, 1.35)), 0.8, "gold", -1, priority=True, metal=True)
    scene.sphere(p(at - vec(0, 0, 1.25)), 0.65, "iron", 1, priority=True)
    scene.mark("glow", p(at))


def _sword(scene: Scene, s: Skeleton, p: Placer) -> None:
    """Espadão: lâmina larga com o miolo em brasa, guarda de ouro em asa e
    pomo de granada. A mão fecha no cabo e o fio aponta para o golpe (``Skeleton.edge``)."""
    w = s.weapon
    guard = s.edge
    hand = s.hand_r
    scene.capsule(p(hand - w * 2.4), p(hand + w * 1.5), 0.7, 0.7, "leather", -1)
    scene.sphere(p(hand - w * 3.0), 1.0, "ember", 1, emissive=True, priority=True)
    for sign in (1.0, -1.0):
        scene.capsule(p(hand + w * 1.9), p(hand + w * 3.0 + guard * 2.9 * sign), 1.0, 0.4, "gold", 0, priority=True, metal=True)
    scene.sphere(p(hand + w * 1.9), 1.05, "gold", 1, priority=True, metal=True)
    scene.slab(p(hand + w * 2.6), p(hand + w * 14.5), p(guard), 1.55, 1.25, 0.42, "silver", 1, priority=True, metal=True)
    scene.slab(p(hand + w * 14.5), p(hand + w * 17.5), p(guard), 1.25, 0.1, 0.42, "silver", 2, priority=True, metal=True)
    # O miolo da lâmina em brasa, da guarda até quase a ponta.
    scene.capsule(p(hand + w * 3.2), p(hand + w * 13.0), 0.5, 0.3, "ember", 1, emissive=True, priority=True)
    scene.mark("weapon_base", p(hand + w * 3.0))
    scene.mark("weapon_tip", p(hand + w * 17.5))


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
