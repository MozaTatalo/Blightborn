"""Gera a folha de sprites da Carcaça (assets/sprites/enemies/husk.png).

Um morto que a praga pôs de pé: corcunda de tumores com espinhos de osso,
costelas à mostra, mortalha em tiras, um braço inchado com garras compridas,
a algema ainda no outro pulso, olhos e pústulas acesos.
"""
from __future__ import annotations

import numpy as np

from common import ASSETS
from gear import cape, cloth, cloth_points, tatters
from rig import Placer, Pose, Skeleton, solve, vec
from sdf import Scene

FRAME_SIZE = (112, 112)
PIVOT = (56, 82)
SCALE = 1.6
RIM_LIGHT = True
DRAMATIC = True
#: Enquadramento do retrato provisório (gen_portraits.py).
PORTRAIT = {"scale": 4.0, "offset": (0, -2), "animation": "idle"}
#: Quanto os trapos abrem para trás em cada animação.
SWAY = {"chase": 1.8, "strike": 3.0, "recover": 1.6, "stagger": -1.0, "windup": 0.2}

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


def dress(scene: Scene, s: Skeleton, place: Placer, sway: float = 0.5) -> None:
    """Veste o esqueleto: carne podre, mortalha em tiras, corcunda de tumores
    com espinhos de osso e o braço direito inchado pela praga."""
    _legs(scene, s, place)
    _torso(scene, s, place, sway)
    _hump(scene, s, place)
    _head(scene, s, place)
    _arms(scene, s, place)
    _shroud(scene, s, place, sway)


def _shroud(scene: Scene, s: Skeleton, p: Placer, sway: float) -> None:
    """Resto da mortalha preso nos espinhos: uma capa rasgada, roxa de praga por dentro."""
    back = -s.forward
    top = s.chest + back * 4.6 + s.spine * 0.4
    cape(scene, p, top, back, s.side, max(float(top[2]) - 3.0, 3.0), 1.0 + sway, 0.8, "rags", "violet",
         phase=2.0 * sway, ripple=0.8, width=3.2, flare=1.3, shade=-1)


def _legs(scene: Scene, s: Skeleton, p: Placer) -> None:
    for index, (hip, knee, foot) in enumerate(((s.hip_l, s.knee_l, s.foot_l), (s.hip_r, s.knee_r, s.foot_r))):
        ankle = foot + vec(0, 0, 1.3)
        scene.capsule(p(hip), p(knee), 1.9, 1.6, "rot", -1)
        # Uma canela já é só osso; a outra ainda tem carne e uma faixa.
        scene.capsule(p(knee), p(ankle), 1.0 if index else 1.5, 0.9 if index else 1.3, "bone" if index else "rot", -2)
        scene.sphere(p(knee), 1.5, "bone" if index else "rags", -1 if index else 1)
        scene.capsule(p(ankle), p(foot + vec(0, 2.4, 0.9)), 1.5, 1.2, "rot", -2)


def _torso(scene: Scene, s: Skeleton, p: Placer, sway: float) -> None:
    back = -s.forward
    scene.capsule(p(s.pelvis), p(s.chest), 3.3, 4.4, "rot", 0)
    # Costelas à mostra de um lado e a barriga aberta, com as tripas pendendo.
    for index in range(3):
        rib = s.chest - s.spine * (1.2 + 1.7 * index) + s.forward * 3.2
        scene.capsule(p(rib + s.side * 0.4), p(rib + s.side * 3.6 - s.forward * 1.2), 0.75, 0.6, "bone", 1, priority=True)
    # O coração da praga aceso atrás das costelas.
    scene.sphere(p(s.chest - s.spine * 2.6 + s.forward * 2.6 + s.side * 1.6), 1.7, "pustule", 1, emissive=True, priority=True)
    belly = s.pelvis + s.spine * 2.6 + s.forward * 2.6 - s.side * 0.6
    scene.sphere(p(belly), 2.5, "gore", 0)
    scene.capsule(p(belly - s.side * 0.8), p(belly - s.side * 1.4 - vec(0, 0, 4.2) + s.forward * 0.6), 1.0, 0.7, "gore", 2)
    # Mortalha: tanga em tiras e um resto de pano atravessado no ombro.
    scene.capsule(p(s.pelvis + s.spine * 1.0), p(s.pelvis - s.spine * 1.6), 3.7, 4.0, "rags", 0)
    for sign, length in ((1.0, 6.5), (-1.0, 5.0)):
        top = s.pelvis + s.forward * 3.4 * sign - s.spine * 0.5
        line = cloth_points(top, back, s.side, length, sway * (0.6 if sign > 0 else 1.2), 0.6 * sign, steps=3)
        cloth(scene, p, line, s.side, 2.6, 2.0, "rags", 1 if sign > 0 else -1, 0.7)
        tatters(scene, p, line[-1], back, s.side, 2.0, (1.8, 0.8, 2.4), sway, "rags", -1)
    sash = cloth_points(s.shoulder_l + back * 2.2 + s.spine * 0.6, back, s.side, 9.0, 1.0 + sway, 1.2, steps=3)
    cloth(scene, p, sash, s.side, 2.2, 1.6, "rags", 2, 0.7)
    tatters(scene, p, sash[-1], back, s.side, 1.6, (2.2, 1.0), sway, "rags", 0)
    scene.capsule(p(s.shoulder_l + s.spine * 0.9), p(s.chest + s.forward * 3.6 - s.side * 2.6 - s.spine * 3.0), 1.5, 1.3, "rags", 2)


def _hump(scene: Scene, s: Skeleton, p: Placer) -> None:
    """Tumores da praga nas costas, espinhos de osso rompendo a pele e pústulas acesas."""
    back = -s.forward
    hump = s.chest + back * 2.8 + s.spine * 0.8
    scene.sphere(p(hump - s.side * 1.4), 3.7, "violet", 0)
    scene.sphere(p(hump + s.side * 2.6 - s.spine * 2.2), 2.8, "violet", -1)
    scene.sphere(p(hump - s.side * 3.4 - s.spine * 2.6 + back * 0.4), 2.2, "violet", 1)
    for side, lean, length in ((-2.4, 0.9, 8.5), (0.6, 0.5, 11.0), (3.2, 1.3, 7.0)):
        root = hump + s.side * side + s.spine * 1.6
        tip = root + s.spine * length * 0.8 + back * length * lean * 0.5 + s.side * side * 0.5
        scene.capsule(p(root), p(tip), 1.1, 0.2, "bone", 1, priority=True)
    main = hump - s.side * 2.8 + s.spine * 2.6 + back * 1.6
    scene.sphere(p(main), 1.5, "pustule", 1, emissive=True, priority=True)
    scene.sphere(p(hump + s.side * 3.4 + back * 1.6 - s.spine * 0.6), 1.0, "pustule", 0, emissive=True, priority=True)
    scene.sphere(p(s.shoulder_r + s.spine * 1.6 + back * 0.6), 0.9, "pustule", -1, emissive=True, priority=True)
    scene.mark("glow", p(main))


def _head(scene: Scene, s: Skeleton, p: Placer) -> None:
    # Cabeça sem pescoço, crânio aparecendo, mandíbula solta, olhos acesos.
    scene.sphere(p(s.head), 3.5, "rot", 1)
    scene.sphere(p(s.head + s.spine * 1.2 - s.side * 1.2 - s.forward * 0.4), 2.7, "bone", -1)
    jaw = s.head + s.forward * 1.9 - s.spine * 2.7
    scene.sphere(p(jaw), 2.2, "gore", -1)
    scene.capsule(p(jaw - s.side * 1.3 + s.forward * 1.5), p(jaw + s.side * 1.3 + s.forward * 1.5), 0.7, 0.7, "bone", 2, priority=True)
    # Coroa de chifres de osso: três pontas tortas para trás.
    for side, length in ((-1.9, 4.6), (0.2, 6.0), (2.1, 4.0)):
        root = s.head + s.spine * 2.6 + s.side * side - s.forward * 0.6
        scene.capsule(p(root), p(root + s.spine * length * 0.8 - s.forward * length * 0.55 + s.side * side * 0.4), 0.95, 0.2, "bone", 2, priority=True)
    scene.mark("head", p(s.head))
    eyes = s.head + s.forward * 3.1 + s.spine * 0.3
    scene.sphere(p(eyes + s.side * 1.4), 0.95, "eye", 0, emissive=True, priority=True)
    scene.sphere(p(eyes - s.side * 1.4), 0.95, "eye", 0, emissive=True, priority=True)


def _arms(scene: Scene, s: Skeleton, p: Placer) -> None:
    # Braço esquerdo: magro, com a algema de quando o enterraram vivo.
    scene.capsule(p(s.shoulder_l), p(s.elbow_l), 1.7, 1.3, "rot", 0)
    scene.capsule(p(s.elbow_l), p(s.hand_l), 1.3, 1.1, "rot", -1)
    wrist = s.elbow_l + (s.hand_l - s.elbow_l) * 0.75
    scene.sphere(p(wrist), 1.6, "iron", 2, priority=True, metal=True)
    for link in (1.6, 3.0):
        scene.sphere(p(wrist - vec(0, 0, link)), 0.8, "iron", 3, priority=True, metal=True)
    _claws(scene, s, p, s.hand_l, 1.5, 2.6, (-0.8, 0.8))
    # Braço direito: inchado de praga, mão enorme, garras compridas de osso.
    scene.capsule(p(s.shoulder_r), p(s.elbow_r), 2.3, 2.0, "rot", 0)
    scene.sphere(p(s.shoulder_r - s.side * 0.6), 2.9, "violet", 0)
    scene.capsule(p(s.elbow_r), p(s.hand_r), 2.2, 2.0, "violet", 1)
    tip = _claws(scene, s, p, s.hand_r, 2.4, 7.0, (-1.5, 0.0, 1.5))
    scene.mark("weapon_base", p(s.elbow_r))
    scene.mark("weapon_tip", p(tip))


def _claws(scene: Scene, s: Skeleton, p: Placer, hand, palm: float, length: float, spread: tuple[float, ...]):
    """Mão com garras de osso abertas em leque. Devolve a ponta da garra do meio."""
    scene.sphere(p(hand), palm, "bone", -1)
    reach = s.forward * 0.75 - s.spine * 0.66
    tips = []
    for offset in spread:
        tips.append(hand + reach * (length + palm * 0.5) + s.side * offset * 1.3)
        scene.capsule(p(hand + s.side * offset * 0.6), p(tips[-1]), 0.9, 0.25, "bone", 2, priority=True)
    return tips[len(tips) // 2]


def frame_scene(animation: str, frame: int, direction: int) -> Scene:
    return build_scene(animation, frame, Placer(direction))


def build_scene(animation: str, frame: int, place) -> Scene:
    """Monta o quadro com um posicionador qualquer (o retrato usa um próprio)."""
    pose, sink = make_pose(animation, frame)
    pose.pelvis = pose.pelvis - vec(0, 0, sink)
    pose.foot_l = pose.foot_l - vec(0, 0, sink)
    pose.foot_r = pose.foot_r - vec(0, 0, sink)
    scene = Scene(clip_ground=sink > 0)
    dress(scene, solve(pose, torso=9.0, neck=1.0, head=3.0, shoulder=4.8, hip=2.6), place, SWAY.get(animation, 0.5))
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
