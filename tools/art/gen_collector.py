"""Gera a folha de sprites da Coletora (assets/sprites/npcs/collector.png).

A negociante do Refúgio: curvada sob uma trouxa enorme, casacão verde-petróleo
em tiras com barra dourada, colar de moedas, chapéu de aba larga e ponta
torta, um corvo pousado na trouxa e um cajado alto com a lamparina pendurada. Só tem a
animação parada (8 direções).
"""
from __future__ import annotations

import numpy as np

import anatomy
from common import ASSETS
from gear import cloth, cloth_points, tatters
from rig import Placer, Pose, Skeleton, solve, vec
from sdf import Scene

UP = vec(0, 0, 1)
FRAME_SIZE = (140, 160)
PIVOT = (70, 122)
SCALE = 2.0
RIM_LIGHT = True
DRAMATIC = True
#: Enquadramento do retrato provisório (gen_portraits.py).
PORTRAIT = {"scale": 3.8, "offset": (0, -2)}

ANIMATIONS = {
    "idle": {"frames": 16, "fps": 8, "loop": True},
}


def make_pose(animation: str, frame: int) -> Pose:
    phase = 2 * np.pi * frame / ANIMATIONS[animation]["frames"]
    breath = np.sin(phase)
    late = np.sin(phase - 1.0)
    # Curvada sob a trouxa: respira fundo, apoiada no cajado, e a mão livre balança de leve.
    pose = Pose(pitch=22.0 - 1.2 * breath)
    pose.breath = breath
    pose.pelvis = vec(0, 0, 10.6 - 0.1 * breath)
    pose.hand_l = vec(2.0, 4.5, -3.0 + 0.25 * breath)   # segura o cajado à frente
    pose.hand_r = vec(-1.2 - 0.25 * late, 1.5 + 0.5 * late, -9.2 + 0.3 * late)
    pose.head = vec(0.15 * late, 0, 0)
    pose.sway = 0.4 + 0.3 * np.sin(phase - 1.0)
    pose.swirl = 0.9 * np.sin(phase - 0.6)             # a lamparina balança no gancho
    pose.flutter = phase
    return pose


def dress(scene: Scene, s: Skeleton, place: Placer, pose: Pose) -> None:
    """Veste o esqueleto: casacão em tiras, a trouxa maior que ela, o chapéu
    de aba larga e o cajado com a lamparina pendurada."""
    p = place
    back = -s.forward
    for sign, hip, knee, ankle, sole in ((1.0, s.hip_l, s.knee_l, s.ankle_l, s.foot_l), (-1.0, s.hip_r, s.knee_r, s.ankle_r, s.foot_r)):
        anatomy.leg(scene, p, hip, knee, ankle, "rags", "leather", (0, -1), thigh=(2.0, 1.5), shin=(1.45, 1.1), calf=1.4, cap=None)
        scene.capsule(p(knee - UP * 1.2), p(knee - UP * 1.5), 1.6, 1.6, "leather", 1)       # dobra do cano da bota
        anatomy.foot(scene, p, ankle, sole, sign, "leather", -2, length=3.0, width=1.05, pointed=0.8)
    _coat(scene, s, p, pose)
    _pack(scene, s, p, pose)
    _head(scene, s, p)
    for sign, shoulder, elbow, hand in ((1.0, s.shoulder_l, s.elbow_l, s.hand_l), (-1.0, s.shoulder_r, s.elbow_r, s.hand_r)):
        forearm = (hand - elbow) / max(float(np.linalg.norm(hand - elbow)), 1e-6)
        wrist = anatomy.arm(scene, p, shoulder, elbow, hand, "teal", "teal", (0, -1), upper_r=(1.75, 1.5), lower_r=(1.5, 1.2), cap=1.9)
        scene.capsule(p(wrist - forearm * 0.9), p(wrist - forearm * 0.3), 1.45, 1.5, "gold", -1)   # punho do casacão
        # Mãos enfaixadas: a esquerda fechada no cajado, a direita solta.
        if sign > 0:
            anatomy.fist(scene, p, hand, UP, forearm, "bone", -1, size=1.0)
        else:
            anatomy.open_hand(scene, p, wrist, forearm, s, sign, "bone", -1, size=1.0, curl=0.7)
    _staff(scene, s, p, pose)


def _head(scene: Scene, s: Skeleton, p: Placer) -> None:
    """Rosto de velha negociante: testa enfaixada, o olho direito bem aberto,
    a moeda de ouro costurada sobre o esquerdo, nariz comprido e um sorriso
    torto. O cachecol fica no pescoço e o chapéu de aba larga por cima."""
    f = anatomy.head_frame(s, level=0.85)
    anatomy.skull(scene, p, f, "skin", -1)
    # Faixas na testa e no alto da cabeça.
    scene.sphere(p(f.on(-0.5, 0, 1.2)), 2.85, "bone", 0)
    anatomy.eye(scene, p, f, -1.0, white="bone", white_tone=2, brow="rags", brow_tone=-3, size=1.15)
    coin = f.on(2.6, 1.15, 0.15)
    scene.sphere(p(coin), 0.85, "gold", 2, emissive=True, priority=True)
    scene.sphere(p(coin + f.fwd * 0.6), 0.3, "gold", -2, emissive=True, priority=True)     # o furo da moeda
    anatomy.nose(scene, p, f, "skin", 0, length=1.5)
    anatomy.mouth(scene, p, f, "gore", -3, width=0.85, height=-1.85, depth=2.5, curve=0.25)
    scene.mark("head", p(f.at))
    collar = s.neck - s.spine * 0.9
    scene.capsule(p(collar - s.side * 1.5), p(collar + s.side * 1.5), 2.3, 2.3, "crimson", 0)
    scene.capsule(p(collar + s.side * 1.6 + s.forward * 1.6), p(collar + s.side * 2.0 + s.forward * 2.2 - UP * 4.0), 0.9, 0.6, "crimson", -1)
    # Chapéu empurrado para a nuca, para o rosto aparecer debaixo da aba.
    scene.ellipsoid(p(f.on(-2.2, 0, 2.9)), (5.8, 5.8, 1.0), "midnight", -1)
    scene.capsule(p(f.on(-1.6, 0, 3.2)), p(f.on(-3.0, 0.6, 7.0)), 2.7, 1.5, "midnight", 0)
    scene.capsule(p(f.on(-3.0, 0.6, 7.0)), p(f.on(-6.2, 2.0, 9.4)), 1.5, 0.4, "midnight", 1)  # ponta torta
    scene.sphere(p(f.on(1.1, 0, 3.7)), 0.9, "gold", 1, priority=True, metal=True)


def _coat(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    back = -s.forward
    anatomy.torso(scene, p, s, "teal", 0, chest=2.1, waist=1.7, hips=2.1, depth=2.1, breath=pose.breath, belly_tone=-1)
    anatomy.yoke(scene, p, s, "teal", 1, radius=1.7, neck=1.2, neck_material="skin", neck_tone=-2, breath=pose.breath)
    scene.slab(p(s.pelvis + s.spine * 1.5), p(s.pelvis - s.spine * 3.0 + back * 0.6), p(s.side), 2.0, 2.4, 2.1, "teal", -1)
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
