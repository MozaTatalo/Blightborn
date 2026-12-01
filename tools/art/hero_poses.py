"""Animações e poses compartilhadas pelos heróis (Andarilho, Penitente).

Cada herói tem a própria roupa (gen_hero.py, gen_penitent.py), mas o corpo se
mexe igual.

Os golpes são escritos em "batidas", não em quadros: 0 a 1 é a antecipação
(o corpo enrola para o lado contrário, o pé da frente sai do chão), 1 a 2 é o
corte (o quadril puxa, o ombro segue, a lâmina vem atrasada e chicoteia no
fim), 2 a 3 é a recuperação (a arma passa do ponto, segura, e volta devagar).
``beat`` diz em que batida cai cada quadro, então dá para mudar a quantidade
de quadros de uma fase sem reescrever as poses. A regra de ouro: muitos
quadros para chegar na antecipação e para voltar, poucos no corte (o olho
completa o arco). A capa anda sempre um tempo atrás do corpo.
"""
from __future__ import annotations

import numpy as np

from rig import Pose, lerp, vec

FRAME_SIZE = (144, 144)
PIVOT = (72, 110)
SCALE = 2.1
#: Proporção chibi: cerca de duas cabeças e meia de altura. As poses são
#: escritas para um corpo alto e encolhidas por estes fatores.
LEG_SCALE = 0.7
#: Quanto encolhem o alcance das mãos, a passada e o avanço do corpo.
REACH = 0.62
#: Ossos dos heróis: (braço, antebraço) e (coxa, canela), em unidades.
ARM_BONES = (3.5, 3.3)
LEG_BONES = (3.9, 3.7)
SHOULDER = 3.3
#: Tronco curto, quase sem pescoço, cabeça grande (raio em ``anatomy.CHIBI_HEAD``).
BUILD = {"torso": 5.8, "neck": 0.5, "head": 4.4, "hip": 1.6}

ANIMATIONS = {
    # Parado: um ciclo de respiração em 2 segundos.
    "idle": {"frames": 12, "fps": 6, "loop": True},
    "move": {"frames": 8, "fps": 12, "loop": True},
    # Golpes: 3 quadros de antecipação, 2 ativos, 4 de recuperação.
    "attack_1": {"frames": 9, "phases": [3, 2, 4]},
    "attack_2": {"frames": 9, "phases": [3, 2, 4]},
    # Golpe pesado: 4 de antecipação, 2 ativos, 4 de recuperação.
    "attack_3": {"frames": 10, "phases": [4, 2, 4]},
    "dodge": {"frames": 4, "fps": 18},
    "hurt": {"frames": 2, "fps": 8},
    "dead": {"frames": 6, "fps": 9},
}

REST_HAND_R = vec(-2.2, 3.0, -7.6)
REST_WEAPON = vec(-0.38, 0.74, -0.46)
STANCE_L = vec(3.0, 1.6, 0)
STANCE_R = vec(-3.0, -1.6, 0)


def beat(animation: str, frame: int) -> float:
    """Batida do quadro: 0-1 antecipação, 1-2 corte, 2-3 recuperação. O
    último quadro de cada fase cai na pose-chave dela (1, 2 e 3)."""
    first = 0
    for index, count in enumerate(ANIMATIONS[animation]["phases"]):
        if frame < first + count:
            return index + (frame - first + 1) / count
        first += count
    return 3.0


def sample(keys: list[tuple], at: float) -> tuple:
    """Interpola uma tabela de chaves ``(batida, valor, valor, ...)``."""
    for before, after in zip(keys, keys[1:]):
        if at <= after[0]:
            t = min(max((at - before[0]) / (after[0] - before[0]), 0.0), 1.0)
            return tuple(lerp(a, b, t) for a, b in zip(before[1:], after[1:]))
    return tuple(keys[-1][1:])


def swing_hand(angle_deg: float, reach: float = 7.0, height: float = -1.5) -> np.ndarray:
    """Mão da arma num arco em volta do peito (0 = frente, + = esquerda)."""
    angle = np.radians(angle_deg)
    return vec(reach * np.sin(angle) + SHOULDER / REACH, reach * np.cos(angle), height)


def swing_weapon(angle_deg: float, tilt: float = -0.12) -> np.ndarray:
    angle = np.radians(angle_deg)
    return vec(np.sin(angle), np.cos(angle), tilt)


SLASH_KEYS = [  # batida, direção da mão (0 = frente, + = esquerda), torção, inclinação, avanço, agachamento, avanço da lâmina, passo, pé no ar, alcance
    (0.00, -50.0, -10.0, 3.0, 0.0, 0.3, 15.0, 0.00, 0.0, 6.0),
    (0.50, -85.0, -26.0, -1.0, -0.8, 0.9, -30.0, 0.10, 0.7, 6.2),
    (1.00, -112.0, -40.0, -6.0, -1.4, 1.5, -50.0, 0.15, 1.4, 6.4),    # enrolado: a lâmina fica para trás do ombro
    (1.50, -15.0, 6.0, 12.0, 2.0, 2.0, -35.0, 1.00, 0.0, 7.6),        # meio do corte: o punho puxa a lâmina
    (2.00, 55.0, 34.0, 17.0, 3.0, 2.3, 14.0, 1.00, 0.0, 7.4),         # estendido: a lâmina chicoteia à frente
    (2.25, 84.0, 42.0, 15.0, 2.8, 2.1, 30.0, 1.00, 0.0, 7.0),         # passa do ponto
    (2.50, 80.0, 40.0, 12.0, 2.4, 1.8, 26.0, 0.90, 0.0, 6.8),         # segura
    (2.75, 55.0, 24.0, 7.0, 1.4, 1.0, 12.0, 0.50, 0.0, 6.4),
    (3.00, 28.0, 8.0, 3.0, 0.4, 0.4, 0.0, 0.15, 0.0, 6.0),
]
#: Altura da mão, caimento da lâmina e quanto o braço estica, por batida: o
#: primeiro corte desce em diagonal, o segundo volta subindo (de revés, com a
#: mão saindo de junto do ombro oposto). Juntos fazem um "X", como num combo de verdade.
SLASH_PATH = {
    1.0: [(0.0, -4.5, -0.30, 1.0), (0.5, -1.0, 0.10, 1.0), (1.0, 2.6, 0.42, 1.0), (1.5, 0.6, 0.12, 1.0), (2.0, -3.0, -0.22, 1.0),
          (2.25, -4.2, -0.34, 1.0), (2.5, -4.4, -0.34, 1.0), (2.75, -4.8, -0.36, 1.0), (3.0, -5.5, -0.40, 1.0)],
    -1.0: [(0.0, -5.0, -0.36, 0.75), (0.5, -4.6, -0.40, 0.65), (1.0, -4.2, -0.44, 0.6), (1.5, -2.4, -0.12, 0.9), (2.0, 1.8, 0.24, 1.0),
           (2.25, 3.0, 0.38, 1.0), (2.5, 2.8, 0.36, 1.0), (2.75, 0.0, 0.05, 1.0), (3.0, -4.5, -0.34, 1.0)],
}


def slash(frame: int, mirror: float) -> Pose:
    """Corte em diagonal. ``mirror`` = 1 desce da direita para a esquerda; -1 volta subindo."""
    at = beat("attack_1", frame)
    aim, twist, pitch, advance, crouch, lead, lunge, lift, reach = sample(SLASH_KEYS, at)
    height, tilt, stretch = sample(SLASH_PATH[mirror], at)
    pose = Pose(pitch=pitch, twist=twist * mirror, roll=0.035 * aim * mirror)
    pose.pelvis = vec(0.01 * aim * mirror, advance, 12 - crouch)
    pose.foot_l = vec(2.8, 1.0 + 4.2 * lunge, lift)
    pose.foot_r = vec(-2.8, -1.2 - 3.2 * lunge, 0)
    # A mão é dada em relação ao tronco (que já torceu); a lâmina, em relação ao chão.
    pose.hand_r = swing_hand((aim - twist) * mirror, reach * stretch, height)
    pose.weapon = swing_weapon((aim + lead) * mirror, tilt)
    # O fio vai na frente: perpendicular à lâmina, no plano do corte.
    pose.edge = np.cross(pose.weapon, vec(0, 0, 1))
    # O braço livre faz o contrapeso: vai à frente na antecipação, abre para trás no corte.
    pose.hand_l = vec(2.4, 0.8 - 0.03 * aim, -6.8 + 0.012 * abs(aim))
    pose.head = vec(0, 0.6 if at > 1.0 else 0.0, 0)
    # A capa fica para trás do giro e alcança o corpo na recuperação.
    pose.sway, swirl = sample([(0.0, 0.8, 1.0), (0.5, 1.0, 2.0), (1.0, 1.2, 2.6), (1.5, 2.6, 0.5), (2.0, 3.2, -3.0),
                               (2.25, 3.0, -4.0), (2.5, 2.4, -3.4), (2.75, 1.6, -1.8), (3.0, 0.9, -0.6)], at)
    pose.swirl = swirl * mirror
    return pose


HEAVY_KEYS = [  # batida, mão direita, arma, inclinação, avanço, altura da bacia, passo, capa
    (0.00, vec(-1.0, 3.2, -5.5), vec(-0.30, 0.74, -0.30), 2.0, 0.0, 12.0, 0.2, 0.6),
    (0.33, vec(1.2, 3.0, 0.5), vec(-0.10, 0.50, 0.86), -3.0, -0.2, 12.1, 0.2, 0.5),
    (0.66, vec(2.0, 0.8, 5.6), vec(0.0, -0.30, 0.95), -11.0, -0.8, 12.4, 0.2, 0.3),
    (1.00, vec(2.0, -1.5, 7.8), vec(0.0, -0.85, 0.52), -20.0, -1.4, 12.7, 0.2, 0.0),   # no alto, na ponta dos pés
    (1.50, vec(2.0, 5.5, 4.2), vec(0.0, 0.50, 0.86), 10.0, 1.8, 10.9, 1.0, 3.0),
    (2.00, vec(2.0, 8.2, -5.5), vec(0.0, 0.90, -0.44), 34.0, 3.6, 9.2, 1.0, 4.0),      # a arma bate no chão
    (2.25, vec(2.0, 8.2, -6.6), vec(0.0, 0.80, -0.60), 39.0, 3.7, 8.7, 1.0, 3.4),      # o corpo afunda atrás dela
    (2.50, vec(2.0, 8.0, -6.3), vec(0.0, 0.82, -0.57), 36.0, 3.6, 8.9, 1.0, 2.8),
    (2.75, vec(1.4, 6.8, -6.0), vec(-0.12, 0.84, -0.50), 24.0, 2.8, 10.0, 0.7, 1.8),
    (3.00, vec(0.2, 4.6, -6.2), vec(-0.28, 0.78, -0.48), 10.0, 1.2, 11.4, 0.2, 0.9),
]


def heavy(frame: int) -> Pose:
    """Golpe pesado: a arma sobe por cima da cabeça com as duas mãos e desce reta."""
    at = beat("attack_3", frame)
    hand, weapon, pitch, advance, height, lunge, sway = sample(HEAVY_KEYS, at)
    pose = Pose(pitch=pitch)
    pose.pelvis = vec(0, advance, height)
    pose.foot_l = vec(2.8, 1.0 + 4.8 * lunge, 1.2 if 0.9 < at < 1.3 else 0.0)
    pose.foot_r = vec(-2.8, -1.2 - 3.4 * lunge, 0)
    pose.hand_r = hand
    pose.weapon = weapon
    # As duas mãos no cabo: a esquerda logo abaixo da direita.
    pose.hand_l = hand + vec(-2 * SHOULDER / REACH + 0.3, 0, 0) - weapon / np.linalg.norm(weapon) * 2.3
    pose.edge = np.cross(weapon, vec(1, 0, 0))   # corte de cima para baixo: o fio no plano vertical
    pose.sway = sway
    return pose


THRUST_KEYS = [  # batida, avanço da mão, altura da mão, inclinação, torção, avanço do corpo, agachamento, passo, capa, giro da capa, mira (caimento da arma)
    (0.00, 3.0, -5.0, 0.0, -10.0, 0.0, 0.3, 0.25, 0.8, 0.4, -0.20),
    (0.50, 1.6, -3.4, -5.0, -22.0, -0.7, 0.7, 0.25, 0.6, 0.8, -0.06),
    (1.00, 0.4, -2.4, -9.0, -32.0, -1.3, 1.1, 0.25, 0.4, 1.0, 0.02),     # recolhida junto ao corpo, mirando
    (1.50, 8.5, -1.6, 10.0, 10.0, 2.0, 1.5, 1.00, 2.6, -0.8, 0.02),
    (2.00, 10.6, -1.5, 15.0, 18.0, 2.8, 1.8, 1.00, 3.4, -1.6, 0.02),     # estendida: o disparo
    (2.25, 8.6, -0.8, 6.0, 10.0, 1.8, 1.4, 0.90, 2.8, -1.2, 0.16),       # o coice levanta a ponta
    (2.50, 7.4, -1.2, 4.0, 6.0, 1.3, 1.1, 0.70, 2.2, -0.9, 0.10),
    (2.75, 5.6, -2.8, 2.0, -2.0, 0.7, 0.7, 0.45, 1.5, -0.4, -0.04),
    (3.00, 3.6, -4.6, 0.0, -8.0, 0.2, 0.4, 0.25, 0.9, 0.0, -0.16),
]


def thrust(animation: str, frame: int, two_handed: bool) -> Pose:
    """Estocada / disparo: a arma recua junto ao corpo, aponta e dá o coice."""
    at = beat(animation, frame)
    reach, height, pitch, twist, advance, crouch, lunge, sway, swirl, aim = sample(THRUST_KEYS, at)
    pose = Pose(pitch=pitch, twist=twist)
    pose.pelvis = vec(0, advance, 12 - crouch)
    pose.foot_l = vec(2.8, 1.0 + 4.0 * lunge, 0)
    pose.foot_r = vec(-2.8, -1.2 - 3.0 * lunge, 0)
    pose.hand_r = vec(-1.0, reach, height)
    pose.weapon = vec(0.0, 1.0, aim)
    # Duas mãos: a esquerda segura a haste mais atrás. Uma mão: a esquerda apoia por baixo.
    pose.hand_l = (pose.hand_r + vec(-2 * SHOULDER + 2.0, -3.0, -0.6)) if two_handed else vec(-3.5, max(reach - 3.0, 1.0), height - 1.0)
    pose.head = vec(0, 0.6 if 1.0 < at <= 2.25 else 0.0, 0)
    pose.sway, pose.swirl = sway, swirl
    return pose


def make_pose(animation: str, frame: int, two_handed: bool = False, style: str = "slash") -> Pose:
    """Pose do quadro. ``two_handed`` põe a mão esquerda no cabo nos cortes;
    ``style`` "thrust" troca os três golpes por estocadas/disparos e "staff"
    faz o mesmo com a haste em pé fora dos golpes."""
    count = ANIMATIONS[animation]["frames"]
    phase = 2 * np.pi * frame / count
    pose = Pose(hand_r=REST_HAND_R.copy(), weapon=REST_WEAPON.copy(), foot_l=STANCE_L.copy(), foot_r=STANCE_R.copy())
    if animation == "idle":
        # Guarda baixa, de lado para o inimigo. Os pés não saem do chão: o
        # peito enche, os ombros sobem, e braços, espada e cabeça acompanham
        # cada um com um pouco de atraso (é o atraso que dá vida).
        breath = np.sin(phase)
        late = np.sin(phase - 0.9)
        later = np.sin(phase - 1.7)
        pose.breath = breath
        pose.twist = -14 + 1.2 * late
        pose.pitch = 3 - 1.3 * breath
        pose.pelvis = vec(0.2 * later, 0, 11.6 - 0.1 * breath)
        pose.hand_r = REST_HAND_R + vec(-0.25 * late, 0.3 * later, 0.45 * late)
        pose.weapon = REST_WEAPON + vec(0, 0, 0.05 * later)
        pose.hand_l = vec(2.6 + 0.3 * late, -0.4 + 0.55 * later, -9.4 + 0.35 * late)
        pose.head = vec(0, 0.12 * later, 0)
        pose.sway = 1.3 + 0.6 * late     # sempre há vento: a capa nunca fica parada
        pose.swirl = 0.9 * np.sin(phase - 1.8)
    elif animation == "move":
        swing = np.sin(phase)
        pose.pitch = 14
        pose.twist = 12 * swing
        pose.roll = 2.0 * np.cos(phase)
        pose.pelvis = vec(0, 0.8, 11.2 + 1.0 * abs(np.cos(phase)))
        pose.foot_l = vec(2.4, 5.4 * swing, 2.8 * max(0.0, np.cos(phase)))
        pose.foot_r = vec(-2.4, -5.4 * swing, 2.8 * max(0.0, -np.cos(phase)))
        # O braço livre balança contra a perna e dobra na frente.
        pose.hand_l = vec(1.4, 0.5 - 4.2 * swing, -8.6 + 1.6 * max(0.0, -swing))
        pose.hand_r = REST_HAND_R + vec(0, 1.6 * swing, 0.4 + 0.4 * abs(swing))
        pose.sway = 3.0 + 0.9 * np.sin(2 * phase - 0.8)
        pose.swirl = -1.2 * np.sin(phase - 0.8)
    elif style in ("thrust", "staff") and animation.startswith("attack"):
        pose = thrust(animation, frame, two_handed)
    elif animation in ("attack_1", "attack_2"):
        pose = slash(frame, 1.0 if animation == "attack_1" else -1.0)
        if two_handed:
            pose.hand_l = pose.hand_r + vec(-2 * SHOULDER / REACH + 1.0, 0, 0) - pose.weapon * 2.8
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
    pose.arm, pose.leg, pose.build, pose.reach = ARM_BONES, LEG_BONES, BUILD, REACH
    pose.pelvis = pose.pelvis * vec(REACH, REACH, 1)
    pose.foot_l, pose.foot_r = pose.foot_l * vec(0.62, REACH, REACH), pose.foot_r * vec(0.62, REACH, REACH)
    return pose
