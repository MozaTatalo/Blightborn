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
    #: Comprimento dos ossos (braço, antebraço) e (coxa, canela), se o
    #: personagem não usa os de ``solve``.
    arm: tuple | None = None
    leg: tuple | None = None
    #: Proporções do corpo que trocam as de ``solve`` (torso, neck, head,
    #: shoulder, hip): é como um personagem vira chibi sem reescrever as poses.
    build: dict | None = None
    #: Escala do alcance das mãos (as poses são escritas para o corpo alto).
    reach: float = 1.0
    #: Respiração (-1 = vazio, 1 = peito cheio): enche o tórax e sobe os ombros.
    breath: float = 0.0
    #: Para onde aponta o fio da lâmina (local). Sem isso, o fio fica para baixo.
    edge: np.ndarray | None = None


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
    ankle_l: np.ndarray | None = None
    ankle_r: np.ndarray | None = None
    #: Direção do fio da arma (unitária, perpendicular a ``weapon``).
    edge: np.ndarray | None = None


#: Altura do tornozelo acima da sola.
ANKLE = 1.3
#: Quanto um membro pode esticar além do comprimento dos ossos antes de a
#: ponta deixar de alcançar o alvo (poses exageradas de golpe).
STRETCH = 1.12


def two_bone(root: np.ndarray, target: np.ndarray, upper: float, lower: float, pole: np.ndarray,
             stretch: float = STRETCH) -> tuple[np.ndarray, np.ndarray]:
    """Cinemática inversa de dois ossos: devolve (junta do meio, ponta).

    Os ossos têm comprimento fixo: se o alvo está perto, a junta dobra para o
    lado de ``pole``; se está longe demais, o membro estica um pouco e depois
    a ponta para antes do alvo."""
    reach = target - root
    distance = max(float(np.linalg.norm(reach)), 1e-6)
    direction = reach / distance
    total = upper + lower
    scale = min(max(distance / total, 1.0), stretch)
    upper, lower = upper * scale, lower * scale
    distance = min(distance, (upper + lower) * 0.999)
    along = (upper * upper - lower * lower + distance * distance) / (2 * distance)
    height = np.sqrt(max(upper * upper - along * along, 0.0))
    side = pole - direction * float(pole @ direction)
    side = side / max(float(np.linalg.norm(side)), 1e-6)
    return root + direction * along + side * height, root + direction * distance


def solve(pose: Pose, torso: float = 9.5, neck: float = 2.2, head: float = 3.4, shoulder: float = 4.3,
          hip: float = 2.2, arm: tuple = (5.6, 5.4), leg: tuple = (5.9, 5.5)) -> Skeleton:
    """Resolve as juntas. Braços e pernas têm ossos de comprimento fixo
    (``arm`` e ``leg``, ou os da própria pose) e dobram por cinemática inversa."""
    arm = pose.arm or arm
    leg = pose.leg or leg
    if pose.build:
        torso, neck, head = pose.build.get("torso", torso), pose.build.get("neck", neck), pose.build.get("head", head)
        shoulder, hip = pose.build.get("shoulder", shoulder), pose.build.get("hip", hip)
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

    def solve_arm(start: np.ndarray, hand: np.ndarray, sign: float) -> tuple[np.ndarray, np.ndarray]:
        hand = hand * pose.reach
        hand_at = start + side * hand[0] + forward * hand[1] + spine * hand[2]
        # O cotovelo aponta para trás, para baixo e para fora.
        return two_bone(start, hand_at, arm[0], arm[1], unit(-forward * 0.8 - spine * 0.35 + side * sign * 0.55))

    elbow_l, hand_l = solve_arm(shoulder_l, pose.hand_l, 1.0)
    elbow_r, hand_r = solve_arm(shoulder_r, pose.hand_r, -1.0)
    flat_side = vec(1, 0, 0)
    hip_l = pose.pelvis + flat_side * hip
    hip_r = pose.pelvis - flat_side * hip

    def solve_leg(hip_at: np.ndarray, foot: np.ndarray, sign: float) -> tuple[np.ndarray, np.ndarray]:
        # O joelho aponta para a frente e um pouco para fora.
        return two_bone(hip_at, foot + vec(0, 0, ANKLE), leg[0], leg[1], unit(vec(0.25 * sign, 1.0, 0.15)))

    knee_l, ankle_l = solve_leg(hip_l, pose.foot_l, 1.0)
    knee_r, ankle_r = solve_leg(hip_r, pose.foot_r, -1.0)
    weapon = unit(pose.weapon)
    return Skeleton(pose.pelvis, spine, forward, side, chest, neck_at, head_at, shoulder_l, shoulder_r,
                    elbow_l, elbow_r, hand_l, hand_r, hip_l, hip_r, knee_l, knee_r,
                    ankle_l - vec(0, 0, ANKLE), ankle_r - vec(0, 0, ANKLE), weapon, ankle_l, ankle_r,
                    blade_edge(weapon, pose.edge))


def blade_edge(weapon: np.ndarray, hint: np.ndarray | None = None) -> np.ndarray:
    """Fio da lâmina: a direção pedida (ou para baixo, como quem carrega a
    espada), sem a parte que corre ao longo da arma."""
    for candidate in (hint, vec(0, 0, -1), vec(1, 0, 0)):
        if candidate is None:
            continue
        across = candidate - weapon * float(candidate @ weapon)
        if float(np.linalg.norm(across)) > 0.25:
            return unit(across)
    return vec(0, 1, 0)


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
