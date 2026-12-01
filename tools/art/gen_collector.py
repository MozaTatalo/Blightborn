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
FRAME_SIZE = (112, 128)
PIVOT = (56, 98)
SCALE = 2.0
#: Quanto as poses encolhem para a proporção chibi.
SHRINK = 0.7
RIM_LIGHT = True
DRAMATIC = True
#: Enquadramento do retrato provisório (gen_portraits.py).
PORTRAIT = {"scale": 3.6, "offset": (0, -4), "tilt": 14.0}

ANIMATIONS = {
    "idle": {"frames": 10, "fps": 5, "loop": True},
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
        anatomy.chibi_leg(scene, p, hip, knee, ankle, sole, sign, "rags", "leather", (0, 0), thigh=1.6, boot=1.7)
        scene.capsule(p(knee - UP * 0.3), p(knee - UP * 0.6), 1.75, 1.75, "leather", 2)       # dobra do cano da bota
    _coat(scene, s, p, pose)
    _pack(scene, s, p, pose)
    _head(scene, s, p)
    for sign, shoulder, elbow, hand in ((1.0, s.shoulder_l, s.elbow_l, s.hand_l), (-1.0, s.shoulder_r, s.elbow_r, s.hand_r)):
        forearm = (hand - elbow) / max(float(np.linalg.norm(hand - elbow)), 1e-6)
        anatomy.chibi_arm(scene, p, shoulder, elbow, hand, "teal", "teal", (1, 0), (1.4, 1.4, 1.6))
        scene.capsule(p(hand - forearm * 1.3), p(hand - forearm * 0.9), 1.65, 1.65, "gold", 0)   # punho do casacão
        anatomy.mitt(scene, p, hand, forearm, "bone", 0, size=1.25, grip=UP if sign > 0 else None)
    _staff(scene, s, p, pose)


def _head(scene: Scene, s: Skeleton, p: Placer) -> None:
    """Rosto de velha negociante no estilo chibi: um olho grande e esperto,
    a moeda de ouro costurada sobre o outro, cabelo roxo em mechas, sorriso
    torto, cachecol no pescoço e o chapéu de aba larga empurrado para a nuca."""
    f = anatomy.head_frame(s, level=0.85)
    r = anatomy.CHIBI_HEAD
    anatomy.chibi_head(scene, p, f)
    anatomy.anime_eye(scene, p, f, -1.0, iris="teal", stern=-0.2)
    coin = f.toward(1.0, 0.42, -0.2, r + 0.2)
    scene.sphere(p(coin), 1.35, "gold", 2, emissive=True, priority=True)
    scene.sphere(p(coin + f.fwd * 1.0), 0.45, "gold", -2, emissive=True, priority=True)     # o furo da moeda
    scene.capsule(p(coin + f.up * 1.6 - f.side * 0.9 + f.fwd * 0.4), p(coin - f.up * 1.6 + f.side * 0.9 + f.fwd * 0.4), 0.22, 0.22, "rags", -3,
                  emissive=True, priority=True)                                               # a linha que a costura
    anatomy.chibi_mouth(scene, p, f, width=0.7, material="gore", tone=-2)
    anatomy.hair(scene, p, f, "violet", tone=1, volume=0.4,
                 bangs=((-0.66, 3.0, -0.4), (-0.2, 2.0, 0.0), (0.3, 2.4, 0.3)),
                 spikes=((-1.0, -0.4, 0.2, 3.0), (1.0, -0.4, 0.2, 3.0), (-0.6, -0.7, 0.8, 4.0), (0.6, -0.7, 0.8, 4.0)))
    scene.mark("head", p(f.at))
    collar = f.on(0.6, 0, -r + 0.6)
    scene.capsule(p(collar - f.side * 1.6), p(collar + f.side * 1.6), 2.2, 2.2, "crimson", 0)
    scene.capsule(p(collar + f.side * 1.8 + f.fwd * 1.6), p(collar + f.side * 2.2 + f.fwd * 2.0 - UP * 3.4), 0.9, 0.6, "crimson", -1)
    # Chapéu empurrado para a nuca, para o rosto aparecer debaixo da aba.
    scene.ellipsoid(p(f.on(-2.4, 0, r - 0.6)), (7.6, 7.6, 1.0), "midnight", 0)
    scene.capsule(p(f.on(-2.0, 0, r - 0.2)), p(f.on(-3.4, 0.6, r + 4.4)), 3.9, 1.8, "midnight", 1)
    scene.capsule(p(f.on(-3.4, 0.6, r + 4.4)), p(f.on(-6.8, 2.2, r + 7.0)), 1.8, 0.4, "midnight", 2)  # ponta torta
    band = [f.on(-2.0 + 3.9 * np.cos(angle), 3.9 * np.sin(angle), r + 0.5) for angle in np.radians((-90, -45, 0, 45, 90))]
    for start, end in zip(band, band[1:]):
        scene.capsule(p(start), p(end), 0.5, 0.5, "gold", 0, priority=True, metal=True)


def _coat(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    back = -s.forward
    anatomy.torso(scene, p, s, "teal", 1, chest=1.5, waist=1.3, hips=1.6, depth=1.8, breath=pose.breath, belly_tone=0)
    scene.capsule(p(s.pelvis + s.spine * 1.0), p(s.pelvis - s.spine * 2.0 + back * 0.4), 2.7, 3.3, "teal", 0)
    for offset, scale, tone in ((-2.3, 0.9, 1), (0.0, 1.0, -1), (2.3, 0.82, 0)):
        top = s.pelvis + s.side * offset + back * 1.8
        line = cloth_points(top, back, s.side, (float(top[2]) - 1.6) * scale, 0.5 + pose.sway, offset * 0.3, lift=0.8, steps=3,
                            ripple=0.5, phase=pose.flutter + offset)
        cloth(scene, p, line, s.side, 2.0, 2.6, "teal", tone, 0.9)
        scene.slab(p(line[-1] - s.side * 2.5), p(line[-1] + s.side * 2.5), p(vec(0, 0, 1)), 0.45, 0.45, 0.55, "gold", -1, priority=True)
        tatters(scene, p, line[-1], back, s.side, 2.6, (1.8, 0.8) if offset else (0.8, 2.2), pose.sway, "teal", tone - 1)
    belt = s.pelvis + s.spine * 1.5
    scene.capsule(p(belt - s.side * 1.2), p(belt + s.side * 1.2), 2.5, 2.5, "leather", 1)
    scene.sphere(p(belt + s.forward * 2.5), 0.9, "gold", 1, priority=True, metal=True)
    # Colar de moedas atravessado no peito.
    for step in range(5):
        at = s.chest + s.forward * 2.6 + s.side * (2.0 - 1.0 * step) - s.spine * (1.2 + 0.8 * (2 - abs(2 - step)))
        scene.sphere(p(at), 0.7, "gold", 1, priority=True, metal=True)
    # Bolsas e as urnas de cinza que ela troca.
    scene.sphere(p(belt - s.side * 2.9 + s.forward * 1.2 - s.spine * 0.8), 1.5, "leather", 2)
    scene.capsule(p(belt + s.side * 3.0 + s.forward * 1.1 - s.spine * 0.3), p(belt + s.side * 3.0 + s.forward * 1.1 - s.spine * 2.0), 1.1, 1.3, "chalk", -1)


def _pack(scene: Scene, s: Skeleton, p: Placer, pose: Pose) -> None:
    """A trouxa: maior que ela, amarrada em cruz, com esteira, panelas e ossos pendurados."""
    back = -s.forward
    pack = s.chest + back * 5.2 + s.spine * 0.6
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
    top = s.hand_l + vec(0, 0, 15.0)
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
    # Proporção chibi: a pose é escrita para o corpo alto e encolhida aqui.
    pose.pelvis = pose.pelvis * vec(SHRINK, SHRINK, SHRINK)
    pose.foot_l, pose.foot_r = pose.foot_l * vec(0.65, SHRINK, SHRINK), pose.foot_r * vec(0.65, SHRINK, SHRINK)
    pose.arm, pose.leg, pose.reach = (3.5, 3.3), (3.8, 3.6), SHRINK
    pose.build = {"torso": 5.6, "neck": 0.5, "head": 4.4, "shoulder": 3.3, "hip": 1.6}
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
