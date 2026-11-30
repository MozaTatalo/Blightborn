"""Gera a folha de sprites da Carcaça (assets/sprites/enemies/husk.png).

Um morto que a praga pôs de pé: corcunda, braços compridos demais, carne
esverdeada, trapos, olhos acesos e tumores da praga brotando das costas.
"""
from __future__ import annotations

import numpy as np

from common import ASSETS
from rig import Placer, Pose, Skeleton, solve, vec
from sdf import Scene

FRAME_SIZE = (64, 64)
PIVOT = (32, 46)
SCALE = 1.2

ANIMATIONS = {
    "spawn": {"frames": 6, "fps": 8},
    "idle": {"frames": 4, "fps": 4, "loop": True},
    "chase": {"frames": 8, "fps": 9, "loop": True},
    # Antecipação: o quadro acompanha o progresso do aviso (0 a 1).
    "windup": {"frames": 4},
    "strike": {"frames": 2, "fps": 16},
    "recover": {"frames": 2, "fps": 3},
    "stagger": {"frames": 2, "fps": 8},
    "dead": {"frames": 6, "fps": 10},
}

HUNCH = 26.0
ARM_L = vec(1.5, 3.0, -10.5)
ARM_R = vec(-1.5, 3.5, -10.0)


def base_pose() -> Pose:
    pose = Pose(pitch=HUNCH, roll=6.0)
    pose.pelvis = vec(0, -1.0, 11.0)
    pose.foot_l = vec(2.8, 0.5, 0)
    pose.foot_r = vec(-2.8, -0.5, 0)
    pose.hand_l, pose.hand_r = ARM_L.copy(), ARM_R.copy()
    pose.head = vec(0.4, 2.2, -2.6)  # cabeça caída para frente
    return pose


def make_pose(animation: str, frame: int) -> tuple[Pose, float]:
    """Devolve (pose, afundamento): o afundamento enterra o corpo no chão."""
    count = ANIMATIONS[animation]["frames"]
    t = frame / count
    phase = 2 * np.pi * t
    pose = base_pose()
    sink = 0.0
    if animation == "spawn":
        rise = (frame + 1) / count
        sink = 24.0 * (1 - rise) ** 1.3
        pose.pitch = HUNCH + 20 * (1 - rise)
        # Os braços saem primeiro, agarrando a borda da cova.
        reach = 1 - rise
        pose.hand_l = ARM_L + vec(1.0, 4.0 * reach, 14.0 * reach)
        pose.hand_r = ARM_R + vec(-1.0, 5.0 * reach, 12.0 * reach)
    elif animation == "idle":
        breath = np.sin(phase)
        pose.pelvis = pose.pelvis + vec(0, 0, 0.3 * breath)
        pose.roll = 6 + 2 * breath
        pose.hand_l = ARM_L + vec(0, 0.5 * breath, 0)
    elif animation == "chase":
        swing = np.sin(phase)
        pose.pitch = HUNCH + 6
        pose.roll = 6 + 7 * swing  # manca de um lado para o outro
        pose.pelvis = vec(0.6 * swing, -0.5, 10.6 + 0.7 * abs(np.cos(phase)))
        pose.foot_l = vec(2.8, 3.6 * swing, 1.8 * max(0.0, np.cos(phase)))
        pose.foot_r = vec(-2.8, -3.2 * swing, 1.2 * max(0.0, -np.cos(phase)))
        # Braços estendidos para a presa, balançando.
        pose.hand_l = vec(1.0, 7.0 - 1.5 * swing, -4.5)
        pose.hand_r = vec(-1.0, 6.0 + 1.5 * swing, -6.0)
    elif animation == "windup":
        power = (frame + 1) / count
        pose.pitch = HUNCH - 34 * power
        pose.pelvis = vec(0, -1.0 - 1.0 * power, 11.0 + 0.6 * power)
        pose.hand_l = vec(2.0, 1.0 - 2.5 * power, -6.0 + 13.0 * power)
        pose.hand_r = vec(-2.0, 1.0 - 2.0 * power, -6.0 + 14.5 * power)
        pose.head = vec(0.4, 2.2 - 1.2 * power, -2.6 + 1.6 * power)
        pose.foot_r = vec(-2.8, -2.0 * power, 0)
    elif animation == "strike":
        pose.pitch = HUNCH + (22 if frame == 0 else 30)
        pose.pelvis = vec(0, 2.0, 9.6)
        pose.foot_l = vec(2.8, 5.0, 0)
        pose.foot_r = vec(-2.8, -3.5, 0)
        drop = 0.0 if frame == 0 else 4.0
        pose.hand_l = vec(1.0, 9.0, -1.0 - drop)
        pose.hand_r = vec(-1.0, 9.5, -0.5 - drop)
    elif animation == "recover":
        pose.pitch = HUNCH + (30 if frame == 0 else 16)
        pose.pelvis = vec(0, 1.5 - frame, 9.8 + 0.6 * frame)
        pose.foot_l = vec(2.8, 4.0 - 2.0 * frame, 0)
        pose.foot_r = vec(-2.8, -3.0 + 1.5 * frame, 0)
        pose.hand_l = vec(1.5, 6.0 - 2.0 * frame, -8.0)
        pose.hand_r = vec(-1.5, 6.5 - 2.0 * frame, -8.5)
    elif animation == "stagger":
        recoil = 1.0 if frame == 0 else 0.6
        pose.pitch = HUNCH - 44 * recoil
        pose.twist = -18 * recoil
        pose.pelvis = vec(0, -2.0 * recoil, 11.0)
        pose.hand_l = vec(4.0, -1.0, -3.0)
        pose.hand_r = vec(-4.5, 0.0, -5.0)
        pose.head = vec(0.4, 0.5, -1.0)
        pose.foot_l = vec(2.8, -2.5 * recoil, 0)
    elif animation == "dead":
        keys = [  # inclinação (para trás), pelve
            (-10, vec(0, -1.5, 10.5)), (-35, vec(0, -3.0, 8.0)), (-62, vec(0, -4.5, 5.0)),
            (-84, vec(0, -5.5, 3.0)), (-90, vec(0, -5.5, 2.6)), (-90, vec(0, -5.5, 2.5)),
        ]
        pose.pitch, pose.pelvis = keys[frame]
        pose.roll = 0
        fall = min(frame / 3, 1.0)
        pose.foot_l = vec(3.0, 3.0 + 3.0 * fall, 0.8 * fall)
        pose.foot_r = vec(-3.0, 2.0 + 4.0 * fall, 0.8 * fall)
        pose.hand_l = vec(4.0 + 2.0 * fall, 0.0, -5.0 + 4.0 * fall)
        pose.hand_r = vec(-4.0 - 2.0 * fall, 0.0, -6.0 + 3.0 * fall)
        pose.head = vec(0.4, 1.0 - fall, -1.5 + fall)
    return pose, sink


def dress(scene: Scene, s: Skeleton, place: Placer) -> None:
    p = place
    back = -s.forward
    for hip, knee, foot in ((s.hip_l, s.knee_l, s.foot_l), (s.hip_r, s.knee_r, s.foot_r)):
        ankle = foot + vec(0, 0, 1.3)
        scene.capsule(p(hip), p(knee), 1.8, 1.5, "rot", -1)
        scene.capsule(p(knee), p(ankle), 1.4, 1.2, "rot", -2)
        scene.capsule(p(ankle), p(foot + vec(0, 2.2, 0.9)), 1.4, 1.2, "rot", -2)
    # Tronco magro, barriga aberta, trapos na cintura.
    scene.capsule(p(s.pelvis), p(s.chest), 3.3, 4.2, "rot", 0)
    scene.sphere(p(s.pelvis + s.spine * 3.6 + s.forward * 2.4), 2.3, "gore", 0)
    scene.capsule(p(s.pelvis + s.spine * 1.0), p(s.pelvis - s.spine * 4.2 + back * 0.6), 3.7, 4.4, "rags", 0)
    scene.capsule(p(s.chest + back * 1.0 + s.side * 2.0), p(s.pelvis + s.spine * 4.0 + back * 2.8 + s.side * 1.0), 2.4, 2.8, "rags", 1)
    # Tumores da praga nas costas, com uma pústula acesa.
    hump = s.chest + back * 2.6 + s.spine * 0.5
    scene.sphere(p(hump - s.side * 1.6), 3.0, "blight", 1)
    scene.sphere(p(hump + s.side * 2.2 - s.spine * 2.4), 2.2, "blight", 0)
    scene.sphere(p(hump - s.side * 2.6 + s.spine * 2.2 + back * 0.8), 1.25, "pustule", 0, emissive=True, priority=True)
    # Cabeça sem pescoço, mandíbula solta, olhos acesos.
    scene.sphere(p(s.head), 3.4, "rot", 1)
    scene.sphere(p(s.head + s.forward * 1.6 - s.spine * 2.4), 2.1, "gore", -1)
    eyes = s.head + s.forward * 3.0 + s.spine * 0.3
    scene.sphere(p(eyes + s.side * 1.35), 0.85, "eye", 0, emissive=True, priority=True)
    scene.sphere(p(eyes - s.side * 1.35), 0.85, "eye", 0, emissive=True, priority=True)
    # Braços compridos, mãos em garra de osso.
    for shoulder, elbow, hand in ((s.shoulder_l, s.elbow_l, s.hand_l), (s.shoulder_r, s.elbow_r, s.hand_r)):
        scene.capsule(p(shoulder), p(elbow), 1.7, 1.3, "rot", 0)
        scene.capsule(p(elbow), p(hand), 1.3, 1.1, "rot", -1)
        scene.sphere(p(hand), 1.6, "bone", -1)
        scene.capsule(p(hand), p(hand + s.forward * 1.6 - s.spine * 1.6), 0.9, 0.5, "bone", 1, priority=True)


def frame_scene(animation: str, frame: int, direction: int) -> Scene:
    pose, sink = make_pose(animation, frame)
    pose.pelvis = pose.pelvis - vec(0, 0, sink)
    pose.foot_l = pose.foot_l - vec(0, 0, sink)
    pose.foot_r = pose.foot_r - vec(0, 0, sink)
    scene = Scene(clip_ground=sink > 0)
    dress(scene, solve(pose, torso=9.0, neck=1.0, head=3.0, shoulder=4.6, hip=2.6), Placer(direction))
    return scene


def main(preview_dir=None, only=None):
    import sheet
    print("Carcaça:")
    if preview_dir:
        return sheet.build("gen_husk", preview_dir / "husk.png", preview_dir / "husk.json", only)
    return sheet.build("gen_husk", ASSETS / "sprites" / "enemies" / "husk.png", ASSETS / "sprites" / "enemies" / "husk.json")


if __name__ == "__main__":
    import sys
    from pathlib import Path
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else None, sys.argv[2:] or None)
