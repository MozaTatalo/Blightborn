"""Gera a folha de sprites do Andarilho (assets/sprites/heroes/wanderer.png).

Cavaleiro errante gótico, de armadura de placas completa: elmo fechado com
viseira em bico, duas fendas de visão e penacho carmesim; couraça com quilha,
espaldares de lâminas, cotoveleiras e joelheiras com asa, manoplas, grevas e
sabatos; capa longa azul-noite com forro carmesim, cachecol vermelho de duas
pontas (a cor que o identifica), filetes de ouro, espada longa com runas de
brasa e a lanterna presa ao cinto.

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
PORTRAIT = {"scale": 4.4, "offset": (0, 2)}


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
    scene.capsule(p(collar - s.side * 1.5 - s.spine * 0.9), p(collar + s.side * 1.5 - s.spine * 0.9), 2.3, 2.3, "crimson", 1)
    for offset, length, tone in ((1.8, 15.0, 2), (0.2, 11.0, 0)):
        knot = s.neck + back * 3.0 + s.side * offset
        tail = cloth_points(knot, back, s.side, length * 0.5, 2.4 + 1.6 * pose.sway, pose.swirl * 0.8 + offset,
                            steps=4, ripple=1.1, phase=pose.flutter + offset)
        cloth(scene, p, tail, s.spine, 1.3, 0.6, "crimson", tone, 0.55)


def _legs(scene: Scene, s: Skeleton, p: Placer) -> None:
    """Pernas de placas: coxote, joelheira com asa, greva e sabato pontudo."""
    for sign, hip, knee, ankle, sole in ((1.0, s.hip_l, s.knee_l, s.ankle_l, s.foot_l), (-1.0, s.hip_r, s.knee_r, s.ankle_r, s.foot_r)):
        front = anatomy.leg(scene, p, hip, knee, ankle, "midnight", "silver", (-1, -1), thigh=(2.1, 1.5), shin=(1.4, 0.95),
                            calf=1.45, cap=None, metal=(False, True))
        # Coxote: a chapa cobre só a frente e o lado de fora da coxa.
        scene.slab(p(hip + (knee - hip) * 0.22 + front * 1.2), p(knee - (knee - hip) * 0.12 + front * 0.9), p(s.side), 1.25, 0.95,
                   0.75, "silver", 0, metal=True)
        # Joelheira: calota pequena, filete de ouro e a asa para fora.
        scene.sphere(p(knee + front * 0.75), 1.3, "silver", 1, metal=True)
        scene.slab(p(knee + front * 0.3 + s.side * sign * 1.0), p(knee + front * 0.1 + s.side * sign * 2.3), p(UP), 0.9, 0.45, 0.35,
                   "silver", 0, metal=True)
        scene.capsule(p(knee + front * 1.0 - UP * 1.25 - s.side * 0.9), p(knee + front * 1.0 - UP * 1.25 + s.side * 0.9), 0.4, 0.4,
                      "gold", 0, priority=True, metal=True)
        toe = anatomy.foot(scene, p, ankle, sole, sign, "silver", -1, length=3.4, width=1.0, pointed=0.45, metal=True)
        scene.sphere(p(toe - UP * 0.1), 0.45, "gold", 0, priority=True, metal=True)


def _torso(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    """Couraça: peitoral com a quilha no meio, placa da barriga, fralda e escarcelas."""
    back = -s.forward
    anatomy.torso(scene, p, s, "silver", 0, chest=2.35, waist=1.45, hips=1.9, depth=2.15, breath=pose.breath, metal=True,
                  belly_tone=-1)
    anatomy.yoke(scene, p, s, "silver", -1, radius=1.45, neck=1.5, neck_material="midnight", neck_tone=-1, breath=pose.breath)
    # Quilha do peitoral e o filete de ouro onde ele encontra a placa da barriga.
    keel = s.forward * (2.55 + 0.25 * pose.breath)
    scene.capsule(p(s.chest - s.spine * 0.2 + keel), p(s.pelvis + s.spine * 4.8 + keel * 0.92), 0.55, 0.4, "silver", 2,
                  priority=True, metal=True)
    seam = s.pelvis + s.spine * 4.5 + s.forward * 1.9
    scene.capsule(p(seam - s.side * 1.9), p(seam + s.side * 1.9), 0.42, 0.42, "gold", 0, priority=True, metal=True)
    scene.sphere(p(s.chest - s.spine * 1.3 + s.forward * 2.95), 0.75, "crimson", 2, priority=True)   # granada no peito
    belt = s.pelvis + s.spine * 2.0
    scene.slab(p(belt - s.spine * 0.5), p(belt + s.spine * 0.5), p(s.side), 2.1, 2.1, 2.0, "leather", -1)
    scene.sphere(p(belt + s.forward * 2.1), 0.9, "gold", 1, priority=True, metal=True)
    # Escarcelas: uma chapa pendurada da fralda sobre cada coxa.
    for sign in (1.0, -1.0):
        top = s.pelvis + s.side * 2.3 * sign + s.forward * 1.5 + s.spine * 0.8
        end = top - s.spine * 3.6 + s.forward * 0.5 + s.side * 0.3 * sign
        scene.slab(p(top), p(end), p(s.side), 1.25, 0.95, 0.5, "silver", 1, metal=True)
        scene.capsule(p(end - s.side * 0.9), p(end + s.side * 0.9), 0.4, 0.4, "gold", -1, priority=True, metal=True)
    # Saiote do gibão por baixo da armadura, aberto na frente.
    for sign in (1.0, -1.0):
        top = s.pelvis + s.side * 2.4 * sign + back * 0.8 - s.spine * 0.4
        line = cloth_points(top, back, s.side, 6.0, 0.4 * pose.sway - 0.4, pose.swirl * 0.5 + sign * 1.0, steps=3,
                            ripple=0.4, phase=pose.flutter + sign)
        cloth(scene, p, line, s.side, 1.9, 2.2, "midnight", 0, 0.7)
        scene.slab(p(line[-1] - s.side * 2.0), p(line[-1] + s.side * 2.0), p(vec(0, 0, 1)), 0.5, 0.5, 0.55, "gold", -1, priority=True)


def _cloak(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    back = -s.forward
    # A capa presa nos ombros por dois broches, caindo até os tornozelos.
    top = s.neck + back * 2.5 - s.spine * 0.9
    cape(scene, p, top, back, s.side, max(float(top[2]) - 1.4, 4.0), 1.2 + pose.sway, pose.swirl, "midnight", "crimson",
         phase=pose.flutter, ripple=1.0, width=4.0, shade=-1)
    for sign in (1.0, -1.0):
        scene.sphere(p(s.neck + s.side * 2.7 * sign + back * 1.2 - s.spine * 0.6), 0.8, "gold", 1, priority=True, metal=True)


def _helm(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    """Elmo fechado: calota com crista, viseira em bico com as duas fendas de
    visão, respiros no lado direito e penacho carmesim. Na fenda esquerda
    brilha o olho cego e branco dele."""
    f = anatomy.head_frame(s)
    back = -f.fwd
    dome = f.on(-0.2, 0, 0.7)
    with scene.blended(0.45):
        scene.sphere(p(dome), 3.25, "silver", 0, metal=True)
        # Viseira e babeira: descem do crânio até o queixo e fecham em bico.
        scene.capsule(p(f.on(0.9, 0, -0.5)), p(f.on(1.5, 0, -2.3)), 2.35, 1.55, "silver", -1, metal=True)
        scene.capsule(p(f.on(2.0, 0, -0.9)), p(f.on(3.5, 0, -1.5)), 1.5, 0.6, "silver", 1, metal=True)
    # Fendas de visão: dois rasgos escuros, um de cada lado do bico.
    for sign in (1.0, -1.0):
        inner = f.toward(1.0, 0.16 * sign, 0.0, 3.42, dome - f.up * 0.35)
        outer = f.toward(0.72, 0.72 * sign, 0.0, 3.42, dome - f.up * 0.35)
        scene.capsule(p(inner), p(outer), 0.42, 0.42, "stone_dark", -4, emissive=True, priority=True)
    scene.sphere(p(f.toward(0.9, 0.42, 0.0, 3.6, dome - f.up * 0.35)), 0.36, "silver", 3, emissive=True, priority=True)
    # Nasal: a barra que separa as duas fendas e desce até o bico.
    scene.capsule(p(f.toward(1.0, 0, 0.12, 3.5, dome)), p(f.on(3.3, 0, -1.2)), 0.42, 0.4, "silver", 2, priority=True, metal=True)
    # Sobrolho da viseira e a crista de ouro, da testa à nuca.
    brow = f.toward(1.0, 0, 0.36, 3.45, dome)
    scene.capsule(p(brow - f.side * 1.9 - f.fwd * 0.5), p(brow), 0.42, 0.42, "gold", 0, priority=True, metal=True)
    scene.capsule(p(brow), p(brow + f.side * 1.9 - f.fwd * 0.5), 0.42, 0.42, "gold", 0, priority=True, metal=True)
    ridge = [f.toward(np.cos(angle), 0, np.sin(angle), 3.45, dome) for angle in np.radians((35, 70, 105, 140, 175))]
    for start, end in zip(ridge, ridge[1:]):
        scene.capsule(p(start), p(end), 0.45, 0.45, "gold", 1, priority=True, metal=True)
    # Respiros: três furos na bochecha direita da viseira.
    for step in range(3):
        scene.sphere(p(f.toward(0.8, -0.55 - 0.16 * step, -0.62 + 0.1 * step, 2.5, f.on(0.9, 0, -0.9))), 0.26, "stone_dark", -4,
                     emissive=True, priority=True)
    # Penacho: crina carmesim presa na nuca, ao vento.
    root = f.toward(-0.75, 0, 0.66, 3.3, dome)
    plume = cloth_points(root, back, f.side, 6.5, 2.2 + 1.5 * pose.sway, pose.swirl * 0.9, lift=1.6, steps=4, ripple=0.9,
                         phase=pose.flutter + 0.6)
    cloth(scene, p, plume, f.up, 0.9, 0.25, "crimson", 1, 0.6)
    scene.mark("head", p(f.at))


def _arms(scene: Scene, s: Skeleton, p: Placer) -> None:
    """Braços de placas: espaldar de lâminas, braçal, cotoveleira com asa,
    avambraço e manopla. A mão direita fecha no cabo; a esquerda fica solta
    (ou fecha no cabo também, quando alcança)."""
    w = s.weapon
    for sign, shoulder, elbow, hand in ((1.0, s.shoulder_l, s.elbow_l, s.hand_l), (-1.0, s.shoulder_r, s.elbow_r, s.hand_r)):
        forearm = unit(hand - elbow)
        wrist = anatomy.arm(scene, p, shoulder, elbow, hand, "midnight", "silver", (0, -1), upper_r=(1.55, 1.3),
                            lower_r=(1.4, 1.0), cap=1.6, metal=(False, True))
        # Braçal: a chapa no lado de fora do braço.
        scene.slab(p(shoulder + (elbow - shoulder) * 0.35 + s.side * sign * 0.7), p(elbow - (elbow - shoulder) * 0.15 + s.side * sign * 0.6),
                   p(s.forward), 1.0, 0.85, 0.7, "silver", 0, metal=True)
        # Cotoveleira com a asa em leque.
        scene.sphere(p(elbow), 1.35, "silver", 1, metal=True)
        scene.slab(p(elbow), p(elbow - s.forward * 1.5 + s.side * sign * 0.9), p(s.spine), 0.9, 0.4, 0.35, "gold", -1, metal=True)
        # Punho largo da manopla, com filete de ouro.
        scene.capsule(p(wrist - forearm * 2.0), p(wrist - forearm * 0.2), 1.15, 1.45, "silver", 1, metal=True)
        scene.capsule(p(wrist - forearm * 0.15), p(wrist + forearm * 0.05), 1.5, 1.5, "gold", -1, metal=True)
        if anatomy.grips(s, hand):
            anatomy.fist(scene, p, hand, w, forearm, "silver", -1, size=1.05, metal=True)
        else:
            anatomy.open_hand(scene, p, wrist, forearm, s, sign, "silver", -1, size=1.05, curl=0.7, metal=True)
    # Espaldares: três lâminas sobrepostas que acompanham o ombro, maiores no braço do escudo.
    for sign, shoulder, size in ((1.0, s.shoulder_l, 1.0), (-1.0, s.shoulder_r, 0.84)):
        out = s.side * sign
        for index, tone in enumerate((1, 0, -1)):
            center = shoulder + s.spine * (1.5 - 1.25 * index) * size + out * (0.3 + 1.0 * index) * size
            slope = unit(out * 0.75 - s.spine * (0.35 + 0.3 * index))
            scene.slab(p(center - s.forward * 1.7 * size), p(center + s.forward * 1.7 * size), p(slope), 1.15 * size, 1.15 * size,
                       0.72 * size, "silver", tone, metal=True)
        rim = shoulder + out * 3.0 * size - s.spine * 1.75 * size
        scene.capsule(p(rim - s.forward * 2.0 * size), p(rim + s.forward * 2.0 * size), 0.45, 0.45, "gold", 0, priority=True, metal=True)
    # Guarda-pescoço: a aba em pé no espaldar esquerdo, que apara o golpe na garganta.
    base = s.shoulder_l + s.spine * 1.9 + s.side * 0.2
    scene.slab(p(base - s.forward * 1.5), p(base + s.forward * 1.5), p(unit(s.spine + s.side * 0.35)), 1.5, 1.5, 0.4, "silver", 1, metal=True)
    crest = base + unit(s.spine + s.side * 0.35) * 1.7
    scene.capsule(p(crest - s.forward * 1.6), p(crest + s.forward * 1.6), 0.4, 0.4, "gold", 1, priority=True, metal=True)


def _lantern(scene: Scene, s: Skeleton, p: Placer) -> None:
    at = s.pelvis + s.side * 4.0 + s.forward * 1.3 - s.spine * 0.5
    scene.sphere(p(at), 1.5, "fire", 1, emissive=True, priority=True)
    scene.sphere(p(at + vec(0, 0, 1.6)), 1.0, "gold", -1, priority=True, metal=True)
    scene.sphere(p(at - vec(0, 0, 1.5)), 0.8, "iron", 1, priority=True)
    scene.mark("glow", p(at))


def _sword(scene: Scene, s: Skeleton, p: Placer) -> None:
    """Espada longa: a mão fecha no meio do cabo, a guarda fica no plano da
    lâmina e o fio aponta para onde o golpe vai (``Skeleton.edge``)."""
    w = s.weapon
    guard = s.edge
    hand = s.hand_r
    scene.capsule(p(hand - w * 3.6), p(hand + w * 1.6), 0.7, 0.7, "leather", -1)
    scene.sphere(p(hand - w * 4.2), 1.05, "crimson", 2, priority=True)      # pomo de granada
    # Guarda dourada reta, com as pontas viradas para a lâmina.
    for sign in (1.0, -1.0):
        scene.capsule(p(hand + w * 2.0), p(hand + w * 2.5 + guard * 3.3 * sign), 0.8, 0.5, "gold", 0, priority=True, metal=True)
    scene.sphere(p(hand + w * 2.0), 0.95, "gold", 1, priority=True, metal=True)
    scene.slab(p(hand + w * 2.6), p(hand + w * 20.5), p(guard), 1.25, 0.9, 0.38, "silver", 1, priority=True, metal=True)
    scene.slab(p(hand + w * 20.5), p(hand + w * 23.5), p(guard), 0.9, 0.1, 0.38, "silver", 2, priority=True, metal=True)
    # Runas de brasa ao longo da lâmina: a espada foi temperada na pira da vila.
    for at in (4.6, 8.0, 11.4):
        scene.sphere(p(hand + w * at), 0.6, "fire", 0, emissive=True, priority=True)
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
