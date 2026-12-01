"""Esqueleto humanoide simples para os personagens.

Uma pose é descrita em coordenadas locais do personagem (x = lado esquerdo
dele, y = para frente, z = para cima) e virada para uma das 8 direções na hora
de montar a cena. Os geradores (gen_hero.py, gen_husk.py) só escrevem poses.
"""
from __future__ import annotations

from dataclasses import dataclass, field

import numpy as np

UP = np.array([0.0, 0.0, 1.0])


def vec(x: float, y: float, z: float) -> np.ndarray:
    return np.array([x, y, z], dtype=np.float64)


def unit(v: np.ndarray) -> np.ndarray:
    return v / max(float(np.linalg.norm(v)), 1e-9)


def lerp(a, b, t: float):
    return a + (b - a) * t


def ease(t: float) -> float:
    t = min(max(t, 0.0), 1.0)
    return t * t * (3 - 2 * t)


@dataclass
class Pose:
    """Pose em coordenadas locais. Ângulos em graus."""
    pelvis: np.ndarray = field(default_factory=lambda: vec(0, 0, 12))
    #: Inclinação do tronco para frente (+) ou para trás (-).
    pitch: float = 0.0
    #: Inclinação lateral do tronco (+ = para a esquerda do personagem).
    roll: float = 0.0
    #: Torção dos ombros em volta do tronco (+ = ombro direito avança).
    twist: float = 0.0
    foot_l: np.ndarray = field(default_factory=lambda: vec(2.4, 0, 0))
    foot_r: np.ndarray = field(default_factory=lambda: vec(-2.4, 0, 0))
    #: Mãos relativas ao ombro, no referencial do tronco (lado, frente, cima).
    hand_l: np.ndarray = field(default_factory=lambda: vec(1.0, 1.0, -9.5))
    hand_r: np.ndarray = field(default_factory=lambda: vec(-1.0, 1.0, -9.5))
    head: np.ndarray = field(default_factory=lambda: vec(0, 0, 0))
    #: Direção da arma (local), se houver.
    weapon: np.ndarray = field(default_factory=lambda: vec(0, 1, 0))
    #: Balanço da capa/trapos para trás (0 = parada).
    sway: float = 0.0
    #: Giro lateral da capa (+ = para a esquerda do personagem): o pano atrasa
    #: em relação ao tronco nos golpes.
    swirl: float = 0.0
    #: Fase (radianos) da onda que corre pelo pano: o vento.
    flutter: float = 0.0


@dataclass
class Skeleton:
    """Juntas resolvidas (locais), prontas para vestir com formas."""
    pelvis: np.ndarray
    spine: np.ndarray          # direção do tronco (unitária)
    forward: np.ndarray        # frente do tronco (unitária, já com torção)
    side: np.ndarray           # lado esquerdo do tronco (unitária)
    chest: np.ndarray
    neck: np.ndarray
    head: np.ndarray
    shoulder_l: np.ndarray
    shoulder_r: np.ndarray
    elbow_l: np.ndarray
    elbow_r: np.ndarray
    hand_l: np.ndarray
    hand_r: np.ndarray
    hip_l: np.ndarray
    hip_r: np.ndarray
    knee_l: np.ndarray
    knee_r: np.ndarray
    foot_l: np.ndarray
    foot_r: np.ndarray
    weapon: np.ndarray


def solve(pose: Pose, torso: float = 9.5, neck: float = 2.2, head: float = 3.4, shoulder: float = 4.3,
          hip: float = 2.2, elbow_bend: float = 1.6, knee_bend: float = 1.4) -> Skeleton:
    pitch, roll, twist = np.radians([pose.pitch, pose.roll, pose.twist])
    spine = unit(vec(np.sin(roll), np.sin(pitch) * np.cos(roll), np.cos(pitch) * np.cos(roll)))
    flat_side = vec(np.cos(twist), -np.sin(twist), 0.0)
    side = unit(flat_side - spine * float(flat_side @ spine))
    forward = unit(np.cross(spine, side))
    chest = pose.pelvis + spine * torso
    neck_at = chest + spine * neck
    head_at = neck_at + spine * head + forward * pose.head[1] + side * pose.head[0] + UP * pose.head[2]
    shoulder_l = chest + side * shoulder
    shoulder_r = chest - side * shoulder

    def arm(start: np.ndarray, hand: np.ndarray, sign: float) -> tuple[np.ndarray, np.ndarray]:
        hand_at = start + side * hand[0] + forward * hand[1] + spine * hand[2]
        middle = (start + hand_at) / 2
        bend = unit(-forward * 0.8 - spine * 0.2 + side * sign * 0.5)
        slack = max(0.0, 1.0 - np.linalg.norm(hand_at - start) / 10.5)
        return middle + bend * (elbow_bend + 4.0 * slack), hand_at

    elbow_l, hand_l = arm(shoulder_l, pose.hand_l, 1.0)
    elbow_r, hand_r = arm(shoulder_r, pose.hand_r, -1.0)
    flat_side = vec(1, 0, 0)
    hip_l = pose.pelvis + flat_side * hip
    hip_r = pose.pelvis - flat_side * hip

    def leg(hip_at: np.ndarray, foot: np.ndarray) -> np.ndarray:
        middle = (hip_at + foot) / 2
        slack = max(0.0, 1.0 - np.linalg.norm(foot - hip_at) / 12.0)
        return middle + vec(0, 1, 0) * (knee_bend + 5.0 * slack)

    return Skeleton(pose.pelvis, spine, forward, side, chest, neck_at, head_at, shoulder_l, shoulder_r,
                    elbow_l, elbow_r, hand_l, hand_r, hip_l, hip_r, leg(hip_l, pose.foot_l),
                    leg(hip_r, pose.foot_r), pose.foot_l, pose.foot_r, unit(pose.weapon))


def direction_basis(direction: int) -> tuple[np.ndarray, np.ndarray]:
    """Eixos do chão (frente, lado esquerdo) para a direção 0..7 (0 = leste,
    horário, como IsoMath.direction_8). A frente em tela vira frente no chão."""
    angle = direction * np.pi / 4
    forward = unit(vec(np.cos(angle), 2.0 * np.sin(angle), 0.0))
    return forward, vec(forward[1], -forward[0], 0.0)


class Placer:
    """Converte pontos locais do personagem para o espaço da câmera."""

    def __init__(self, direction: int) -> None:
        self.forward, self.left = direction_basis(direction)

    def __call__(self, local: np.ndarray) -> np.ndarray:
        return self.left * local[0] + self.forward * local[1] + UP * local[2]


def sheet_layout(animations: dict[str, dict]) -> tuple[dict[str, dict], int]:
    """Atribui a coluna inicial de cada animação na folha. Devolve (meta, total)."""
    meta, column = {}, 0
    for name, spec in animations.items():
        meta[name] = {"start": column, "count": spec["frames"], "fps": spec.get("fps", 8), "loop": spec.get("loop", False)}
        if "phases" in spec:
            meta[name]["phases"] = spec["phases"]
        column += spec["frames"]
    return meta, column
