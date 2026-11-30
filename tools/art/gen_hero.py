"""Gera a folha de sprites do herói (assets/sprites/heroes/wanderer.png).

O herói provisório: um andarilho encapuzado, manto escuro, cachecol vermelho
(a cor que o identifica), espada longa e a lanterna presa ao cinto.
"""
from __future__ import annotations

import numpy as np

from common import ASSETS
from rig import Placer, Pose, Skeleton, lerp, solve, unit, vec
from sdf import Scene

FRAME_SIZE = (64, 64)
PIVOT = (32, 46)
SCALE = 1.2

ANIMATIONS = {
    "idle": {"frames": 4, "fps": 4, "loop": True},
    "move": {"frames": 8, "fps": 12, "loop": True},
    # Golpes: 2 quadros de antecipação, 2 ativos, 2 de recuperação.
    "attack_1": {"frames": 6, "phases": [2, 2, 2]},
    "attack_2": {"frames": 6, "phases": [2, 2, 2]},
    # Golpe pesado: 3 de antecipação, 2 ativos, 2 de recuperação.
    "attack_3": {"frames": 7, "phases": [3, 2, 2]},
    "dodge": {"frames": 4, "fps": 18},
    "hurt": {"frames": 2, "fps": 8},
    "dead": {"frames": 6, "fps": 9},
}

REST_HAND_R = vec(-1.5, 2.6, -8.0)
REST_WEAPON = vec(-0.2, 0.78, -0.5)


def swing_hand(angle_deg: float, reach: float = 6.5, height: float = -1.5) -> np.ndarray:
    """Mão da espada num arco em volta do peito (0 = frente, + = esquerda)."""
    angle = np.radians(angle_deg)
    return vec(reach * np.sin(angle) + 4.3, reach * np.cos(angle), height)


def swing_weapon(angle_deg: float, tilt: float = -0.12) -> np.ndarray:
    angle = np.radians(angle_deg)
    return vec(np.sin(angle), np.cos(angle), tilt)


def slash(frame: int, mirror: float) -> Pose:
    """Corte horizontal. ``mirror`` = 1 vai da direita para a esquerda; -1 volta."""
    keys = [  # ângulo da mão, torção, inclinação, avanço
        (-95, -18, 0, 0.0), (-140, -32, -5, -0.5),
        (-25, 8, 10, 1.5), (75, 30, 14, 2.0),
        (112, 36, 11, 1.5), (55, 16, 4, 0.5),
    ]
    angle, twist, pitch, advance = keys[frame]
    angle, twist = angle * mirror, twist * mirror
    pose = Pose(pitch=pitch, twist=twist)
    lunge = 1.0 if frame >= 2 else 0.3
    pose.pelvis = vec(0, advance, 12 - 1.2 * lunge)
    pose.foot_l = vec(2.4, 1.0 + 3.2 * lunge, 0)
    pose.foot_r = vec(-2.4, -1.0 - 2.6 * lunge, 0)
    pose.hand_r = swing_hand(angle)
    pose.weapon = swing_weapon(angle + twist)
    pose.hand_l = vec(1.5, -1.0 - mirror * 1.5, -7.5)
    pose.sway = 1.5 if frame in (2, 3) else 0.5
    return pose


def heavy(frame: int) -> Pose:
    keys = [  # mão direita, arma, inclinação, pelve (y, z)
        (vec(1.5, 2.0, 3.0), vec(0, -0.2, 1.0), -5, (0.0, 12.0)),
        (vec(2.0, 0.0, 6.0), vec(0, -0.55, 0.83), -12, (-0.5, 12.4)),
        (vec(2.0, -1.0, 7.0), vec(0, -0.78, 0.62), -17, (-1.0, 12.4)),
        (vec(2.0, 5.0, 3.0), vec(0, 0.7, 0.7), 12, (1.5, 11.0)),
        (vec(2.0, 7.5, -5.0), vec(0, 0.9, -0.42), 30, (3.0, 9.8)),
        (vec(2.0, 7.5, -5.5), vec(0, 0.84, -0.54), 32, (3.0, 9.6)),
        (vec(0.5, 5.0, -6.0), vec(-0.2, 0.8, -0.5), 15, (1.5, 11.0)),
    ]
    hand, weapon, pitch, (advance, height) = keys[frame]
    pose = Pose(pitch=pitch)
    pose.pelvis = vec(0, advance, height)
    lunge = 1.0 if frame >= 3 else 0.2
    pose.foot_l = vec(2.4, 1.0 + 4.0 * lunge, 0)
    pose.foot_r = vec(-2.4, -1.0 - 3.0 * lunge, 0)
    pose.hand_r = hand
    pose.hand_l = hand + vec(-7.4, 0.4, -1.0)  # as duas mãos no cabo
    pose.weapon = weapon
    pose.sway = 2.0 if frame in (3, 4) else 0.6
    return pose


def make_pose(animation: str, frame: int) -> Pose:
    count = ANIMATIONS[animation]["frames"]
    t = frame / count
    phase = 2 * np.pi * t
    pose = Pose(hand_r=REST_HAND_R.copy(), weapon=REST_WEAPON.copy())
    if animation == "idle":
        breath = np.sin(phase)
        pose.pelvis = vec(0, 0, 12 + 0.3 * breath)
        pose.hand_r = REST_HAND_R + vec(0, 0, 0.4 * breath)
        pose.sway = 0.3 + 0.3 * breath
    elif animation == "move":
        swing = np.sin(phase)
        pose.pitch = 8
        pose.twist = 9 * swing
        pose.pelvis = vec(0, 0.5, 11.4 + 0.8 * abs(np.cos(phase)))
        pose.foot_l = vec(2.4, 4.4 * swing, 2.2 * max(0.0, np.cos(phase)))
        pose.foot_r = vec(-2.4, -4.4 * swing, 2.2 * max(0.0, -np.cos(phase)))
        pose.hand_l = vec(1.0, 0.5 - 3.4 * swing, -8.8)
        pose.hand_r = REST_HAND_R + vec(0, 1.3 * swing, 0)
        pose.sway = 1.6 + 0.6 * np.sin(2 * phase)
    elif animation == "attack_1":
        pose = slash(frame, 1.0)
    elif animation == "attack_2":
        pose = slash(frame, -1.0)
    elif animation == "attack_3":
        pose = heavy(frame)
    elif animation == "dodge":
        keys = [  # inclinação, pelve, pé esquerdo, pé direito
            (38, vec(0, 1.0, 9.6), vec(2.4, -3.5, 0), vec(-2.4, 3.0, 1.0)),
            (66, vec(0, 2.0, 6.6), vec(2.4, -2.0, 2.0), vec(-2.4, 1.5, 0.5)),
            (80, vec(0, 2.0, 5.6), vec(2.4, -4.5, 1.5), vec(-2.4, -1.0, 0.5)),
            (42, vec(0, 1.0, 9.0), vec(2.4, 3.2, 0), vec(-2.4, -3.2, 0)),
        ]
        pose.pitch, pose.pelvis, pose.foot_l, pose.foot_r = keys[frame]
        pose.hand_l = vec(1.5, -3.0, -6.0)
        pose.hand_r = vec(-2.0, -2.5, -6.5)
        pose.weapon = vec(-0.3, -0.85, -0.2)
        pose.sway = 3.0
    elif animation == "hurt":
        recoil = 1.0 if frame == 0 else 0.55
        pose.pitch = -22 * recoil
        pose.twist = 16 * recoil
        pose.pelvis = vec(0, -1.2 * recoil, 11.5)
        pose.hand_l = vec(3.0, -2.0, -5.0)
        pose.hand_r = vec(-4.0, -1.0, -6.5)
        pose.head = vec(0, -1.0 * recoil, 0)
        pose.weapon = vec(-0.6, 0.3, -0.6)
        pose.foot_r = vec(-2.4, -2.5 * recoil, 0)
    elif animation == "dead":
        keys = [  # inclinação, pelve, pés (y), mãos (frente, cima)
            (-12, vec(0, -1.0, 11.5), 0.0, (1.0, -8.0)),
            (10, vec(0, 0.0, 7.6), -4.0, (2.0, -7.0)),
            (40, vec(0, 1.5, 5.6), -5.0, (3.0, -5.0)),
            (72, vec(0, 3.0, 3.6), -6.5, (1.5, 0.0)),
            (88, vec(0, 4.0, 2.7), -7.5, (0.8, 3.5)),
            (90, vec(0, 4.0, 2.6), -7.5, (0.6, 4.0)),
        ]
        pitch, pelvis, feet, (hand_forward, hand_up) = keys[frame]
        pose.pitch, pose.pelvis = pitch, pelvis
        pose.foot_l = vec(2.6, feet, 0.8 if frame else 0)
        pose.foot_r = vec(-2.6, feet - 1.0, 0.8 if frame else 0)
        pose.hand_l = vec(2.5, hand_forward, hand_up)
        pose.hand_r = vec(-3.0, hand_forward, hand_up - 1.0)
        pose.weapon = lerp(REST_WEAPON, vec(-0.5, 0.85, 0.0), min(frame / 3, 1.0))
    return pose


def dress(scene: Scene, s: Skeleton, place: Placer, pose: Pose) -> None:
    """Veste o esqueleto: manto, capuz, cachecol, espada e lanterna."""
    p = place
    for hip, knee, foot in ((s.hip_l, s.knee_l, s.foot_l), (s.hip_r, s.knee_r, s.foot_r)):
        ankle = foot + vec(0, 0, 1.4)
        scene.capsule(p(hip), p(knee), 2.0, 1.8, "rags", 1)
        scene.capsule(p(knee), p(ankle), 1.7, 1.6, "leather", -1)
        scene.capsule(p(ankle), p(foot + vec(0, 2.0, 1.1)), 1.6, 1.4, "leather", -2)
    back = -s.forward
    # Gibão de couro no tronco e cinto; o manto fica nas costas e nos ombros.
    scene.capsule(p(s.pelvis + s.spine * 1.0), p(s.chest), 3.5, 4.0, "leather", 1)
    belt = s.pelvis + s.spine * 2.2
    scene.capsule(p(belt - s.side * 1.6), p(belt + s.side * 1.6), 3.2, 3.2, "leather", -2)
    scene.capsule(p(s.pelvis + s.spine * 1.2), p(s.pelvis - s.spine * 3.4 + back * 0.4), 3.7, 4.3, "cloak", 1)
    scene.capsule(p(s.neck + back * 2.2), p(s.pelvis - s.spine * 5.0 + back * (3.2 + pose.sway)), 3.0, 4.2, "cloak", 0)
    # Cachecol vermelho, com a ponta ao vento.
    collar = s.neck - s.spine * 0.6
    scene.capsule(p(collar - s.side * 1.5), p(collar + s.side * 1.5), 3.4, 3.4, "scarf", 0)
    scene.capsule(p(s.neck + back * 3.0 + s.side * 1.5), p(s.neck + back * (5.4 + 1.3 * pose.sway) + s.side * 2.8 - s.spine * 5.0), 1.5, 1.0, "scarf", 1)
    # Capuz: nuca, pico e aba; o rosto aparece só de frente.
    scene.sphere(p(s.head), 3.8, "cloak", 1)
    scene.sphere(p(s.head + back * 1.6 + s.spine * 0.9), 3.2, "cloak", 0)
    scene.sphere(p(s.head + s.forward * 1.7 - s.spine * 0.7), 2.9, "skin", 0)
    brim = s.head + s.forward * 2.2 + s.spine * 2.4
    scene.capsule(p(brim - s.side * 1.7), p(brim + s.side * 1.7), 1.5, 1.5, "cloak", -1)
    for shoulder, elbow, hand in ((s.shoulder_l, s.elbow_l, s.hand_l), (s.shoulder_r, s.elbow_r, s.hand_r)):
        scene.capsule(p(shoulder), p(elbow), 1.85, 1.6, "cloak", 2)
        scene.capsule(p(elbow), p(hand), 1.4, 1.3, "leather", 0)
        scene.sphere(p(hand), 1.4, "skin", 1)
    scene.sphere(p(s.shoulder_l + s.spine * 0.7), 2.35, "iron", 2)
    scene.sphere(p(s.pelvis + s.side * 3.9 + s.forward * 1.2 + s.spine * 0.6), 1.3, "fire", 1, emissive=True, priority=True)
    # Espada: cabo, guarda e lâmina que afina.
    w = s.weapon
    guard = unit(np.cross(w, s.spine) if abs(float(w @ s.spine)) < 0.95 else np.cross(w, s.forward))
    scene.capsule(p(s.hand_r - w * 1.6), p(s.hand_r + w * 1.8), 0.8, 0.8, "leather", -1)
    scene.capsule(p(s.hand_r + w * 2.1 - guard * 2.1), p(s.hand_r + w * 2.1 + guard * 2.1), 0.8, 0.8, "iron", 3, priority=True)
    scene.capsule(p(s.hand_r + w * 2.5), p(s.hand_r + w * 15.5), 0.9, 0.55, "steel", 1, priority=True)


def frame_scene(animation: str, frame: int, direction: int) -> Scene:
    pose = make_pose(animation, frame)
    scene = Scene()
    dress(scene, solve(pose), Placer(direction), pose)
    return scene


def main(preview_dir=None, only=None):
    import sheet
    print("Herói:")
    if preview_dir:
        return sheet.build("gen_hero", preview_dir / "wanderer.png", preview_dir / "wanderer.json", only)
    return sheet.build("gen_hero", ASSETS / "sprites" / "heroes" / "wanderer.png", ASSETS / "sprites" / "heroes" / "wanderer.json")


if __name__ == "__main__":
    import sys
    from pathlib import Path
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else None, sys.argv[2:] or None)
