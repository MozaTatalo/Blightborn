"""Animações e poses compartilhadas pelos heróis (Andarilho, Penitente).

Cada herói tem a própria roupa (gen_hero.py, gen_penitent.py), mas o corpo se
mexe igual. O peso dos golpes vem daqui: antecipação funda (o corpo enrola
para o lado contrário), passo largo no quadro ativo, a arma passando do ponto
antes de voltar, e a capa sempre um quadro atrasada.
"""
from __future__ import annotations

import numpy as np

from rig import Pose, lerp, vec

FRAME_SIZE = (144, 144)
PIVOT = (72, 110)
SCALE = 1.6
#: Pernas mais compridas que o esqueleto padrão: figura alta e esguia.
LEG_SCALE = 1.3
#: Ombros um pouco mais largos que o esqueleto padrão: silhueta de herói.
SHOULDER = 4.8

ANIMATIONS = {
    "idle": {"frames": 6, "fps": 5, "loop": True},
    "move": {"frames": 8, "fps": 12, "loop": True},
    # Golpes: 2 quadros de antecipação, 2 ativos, 3 de recuperação.
    "attack_1": {"frames": 7, "phases": [2, 2, 3]},
    "attack_2": {"frames": 7, "phases": [2, 2, 3]},
    # Golpe pesado: 3 de antecipação, 2 ativos, 3 de recuperação.
    "attack_3": {"frames": 8, "phases": [3, 2, 3]},
    "dodge": {"frames": 4, "fps": 18},
    "hurt": {"frames": 2, "fps": 8},
    "dead": {"frames": 6, "fps": 9},
}

REST_HAND_R = vec(-2.2, 3.0, -7.6)
REST_WEAPON = vec(-0.38, 0.74, -0.46)
STANCE_L = vec(3.0, 1.6, 0)
STANCE_R = vec(-3.0, -1.6, 0)


def swing_hand(angle_deg: float, reach: float = 7.0, height: float = -1.5) -> np.ndarray:
    """Mão da arma num arco em volta do peito (0 = frente, + = esquerda)."""
    angle = np.radians(angle_deg)
    return vec(reach * np.sin(angle) + SHOULDER, reach * np.cos(angle), height)


def swing_weapon(angle_deg: float, tilt: float = -0.12) -> np.ndarray:
    angle = np.radians(angle_deg)
    return vec(np.sin(angle), np.cos(angle), tilt)


def slash(frame: int, mirror: float) -> Pose:
    """Corte horizontal. ``mirror`` = 1 vai da direita para a esquerda; -1 volta."""
    keys = [  # ângulo da mão, torção, inclinação, avanço, agachamento, altura da mão
        (-105, -24, 2, -0.4, 0.6, -0.5), (-155, -44, -7, -1.2, 1.3, 0.5),
        (-28, 12, 13, 2.2, 2.0, -1.5), (84, 38, 17, 3.0, 2.2, -2.5),
        (128, 46, 14, 2.6, 1.9, -3.0), (104, 36, 9, 1.6, 1.2, -3.0), (52, 14, 4, 0.5, 0.5, -4.0),
    ]
    angle, twist, pitch, advance, crouch, height = keys[frame]
    angle, twist = angle * mirror, twist * mirror
    pose = Pose(pitch=pitch, twist=twist)
    lunge = 1.0 if 2 <= frame <= 5 else 0.25
    pose.pelvis = vec(0, advance, 12 - crouch)
    pose.foot_l = vec(2.8, 1.0 + 4.2 * lunge, 0)
    pose.foot_r = vec(-2.8, -1.2 - 3.2 * lunge, 0)
    pose.hand_r = swing_hand(angle, height=height)
    pose.weapon = swing_weapon(angle + twist, -0.06 if frame < 4 else -0.25)
    pose.hand_l = vec(1.8, -1.0 - mirror * 2.0, -7.0)
    pose.head = vec(0, 0.6 if frame >= 2 else 0, 0)
    # A capa fica para trás do giro e alcança o corpo na recuperação.
    pose.sway = (0.8, 1.2, 2.6, 3.2, 2.4, 1.4, 0.8)[frame]
    pose.swirl = mirror * (1.5, 2.5, -1.0, -3.5, -4.0, -2.0, -0.6)[frame]
    return pose


def heavy(frame: int) -> Pose:
    keys = [  # mão direita, arma, inclinação, pelve (y, z)
        (vec(1.5, 2.0, 3.0), vec(0, -0.2, 1.0), -5, (0.0, 12.0)),
        (vec(2.0, 0.0, 6.5), vec(0, -0.55, 0.83), -13, (-0.6, 12.5)),
        (vec(2.0, -1.5, 7.5), vec(0, -0.82, 0.57), -20, (-1.4, 12.6)),
        (vec(2.0, 5.5, 3.0), vec(0, 0.7, 0.7), 14, (2.0, 10.6)),
        (vec(2.0, 8.0, -5.5), vec(0, 0.9, -0.44), 34, (3.6, 9.2)),
        (vec(2.0, 8.0, -6.2), vec(0, 0.82, -0.57), 38, (3.6, 8.8)),
        (vec(1.6, 7.0, -6.0), vec(-0.1, 0.84, -0.53), 28, (3.0, 9.6)),
        (vec(0.5, 5.0, -6.0), vec(-0.25, 0.8, -0.5), 13, (1.5, 11.2)),
    ]
    hand, weapon, pitch, (advance, height) = keys[frame]
    pose = Pose(pitch=pitch)
    pose.pelvis = vec(0, advance, height)
    lunge = 1.0 if 3 <= frame <= 6 else 0.2
    pose.foot_l = vec(2.8, 1.0 + 4.8 * lunge, 0)
    pose.foot_r = vec(-2.8, -1.2 - 3.4 * lunge, 0)
    pose.hand_r = hand
    pose.hand_l = hand + vec(-2 * SHOULDER + 1.2, 0.4, -1.0)  # as duas mãos no cabo
    pose.weapon = weapon
    pose.sway = (0.4, 0.2, 0.0, 3.2, 4.0, 3.0, 1.8, 0.9)[frame]
    return pose


def thrust(frame: int, count: int, two_handed: bool) -> Pose:
    """Estocada / disparo: a arma recua junto ao corpo, aponta e dá o coice."""
    keys = [  # avanço da mão, altura da mão, inclinação, torção, avanço do corpo, agachamento
        (2.0, -4.0, -4, -20, -0.6, 0.6), (0.5, -2.5, -8, -30, -1.2, 1.0),
        (9.5, -1.5, 12, 14, 2.4, 1.6), (10.5, -1.5, 15, 18, 2.8, 1.8),
        (7.5, -1.0, 4, 8, 1.4, 1.2), (6.0, -2.0, 2, 2, 0.8, 0.8), (4.0, -4.0, 0, -8, 0.3, 0.4),
    ]
    # O golpe forte (8 quadros) segura a mira um quadro a mais.
    index = frame if count == 7 else (0, 1, 1, 2, 3, 4, 5, 6)[frame]
    reach, height, pitch, twist, advance, crouch = keys[index]
    pose = Pose(pitch=pitch, twist=twist)
    forward = index in (2, 3)
    pose.pelvis = vec(0, advance, 12 - crouch)
    pose.foot_l = vec(2.8, 1.0 + (4.0 if forward else 1.2), 0)
    pose.foot_r = vec(-2.8, -1.2 - (3.0 if forward else 1.0), 0)
    pose.hand_r = vec(-1.0, reach, height)
    pose.weapon = vec(0.0, 1.0, 0.12 if index == 4 else 0.02)
    pose.hand_l = (pose.hand_r + vec(-2 * SHOULDER + 2.0, -3.0, -0.6)) if two_handed else vec(-3.5, max(reach - 3.0, 1.0), height - 1.0)
    pose.head = vec(0, 0.6 if forward else 0, 0)
    pose.sway = (0.8, 0.4, 2.8, 3.4, 2.2, 1.4, 0.8)[index]
    pose.swirl = (0.5, 1.0, -1.0, -1.6, -1.0, -0.5, 0.0)[index]
    return pose


def make_pose(animation: str, frame: int, two_handed: bool = False, style: str = "slash") -> Pose:
    """Pose do quadro. ``two_handed`` põe a mão esquerda no cabo nos cortes;
    ``style`` "thrust" troca os três golpes por estocadas/disparos e "staff"
    faz o mesmo com a haste em pé fora dos golpes."""
    count = ANIMATIONS[animation]["frames"]
    phase = 2 * np.pi * frame / count
    pose = Pose(hand_r=REST_HAND_R.copy(), weapon=REST_WEAPON.copy(), foot_l=STANCE_L.copy(), foot_r=STANCE_R.copy())
    if animation == "idle":
        # Guarda baixa, de lado para o inimigo; o peito sobe e a capa respira.
        breath = np.sin(phase)
        late = np.sin(phase - 0.9)
        pose.twist = -14
        pose.pitch = 3
        pose.pelvis = vec(0, 0, 11.6 + 0.35 * breath)
        pose.hand_r = REST_HAND_R + vec(0, 0, 0.5 * late)
        pose.hand_l = vec(1.6, 0.6, -8.6 + 0.4 * late)
        pose.sway = 1.3 + 0.6 * late     # sempre há vento: a capa nunca fica parada
        pose.swirl = 0.9 * np.sin(phase - 1.8)
    elif animation == "move":
        swing = np.sin(phase)
        pose.pitch = 14
        pose.twist = 12 * swing
        pose.pelvis = vec(0, 0.8, 11.2 + 1.0 * abs(np.cos(phase)))
        pose.foot_l = vec(2.4, 5.4 * swing, 2.8 * max(0.0, np.cos(phase)))
        pose.foot_r = vec(-2.4, -5.4 * swing, 2.8 * max(0.0, -np.cos(phase)))
        pose.hand_l = vec(1.2, 0.5 - 4.0 * swing, -8.4)
        pose.hand_r = REST_HAND_R + vec(0, 1.6 * swing, 0.4)
        pose.sway = 3.0 + 0.9 * np.sin(2 * phase - 0.8)
        pose.swirl = -1.2 * np.sin(phase - 0.8)
    elif style in ("thrust", "staff") and animation.startswith("attack"):
        pose = thrust(frame, count, two_handed)
    elif animation in ("attack_1", "attack_2"):
        pose = slash(frame, 1.0 if animation == "attack_1" else -1.0)
        if two_handed:
            pose.hand_l = pose.hand_r + vec(-2 * SHOULDER + 1.0, 0, 0) - pose.weapon * 2.8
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
        pose.sway = 4.0
    elif animation == "hurt":
        recoil = 1.0 if frame == 0 else 0.55
        pose.pitch = -24 * recoil
        pose.twist = 18 * recoil
        pose.pelvis = vec(0, -1.4 * recoil, 11.4)
        pose.hand_l = vec(3.0, -2.0, -5.0)
        pose.hand_r = vec(-4.0, -1.0, -6.5)
        pose.head = vec(0, -1.0 * recoil, 0)
        pose.weapon = vec(-0.6, 0.3, -0.6)
        pose.foot_r = vec(-2.8, -3.0 * recoil, 0)
        pose.sway = -1.0 * recoil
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
        pose.sway = 0.3
    if style == "staff" and animation in ("idle", "move", "dodge", "hurt"):
        pose.weapon = vec(-0.08, 0.16, 1.0)   # haste em pé, chamas para o alto
    pose.flutter = phase if ANIMATIONS[animation].get("loop") else 1.3 * frame
    pose.pelvis = pose.pelvis * vec(1, 1, LEG_SCALE)
    return pose
