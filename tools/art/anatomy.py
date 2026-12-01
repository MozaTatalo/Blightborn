"""Anatomia dos personagens: o corpo como corpo, não como bolas e tubos.

O ``rig.solve`` entrega o esqueleto (ossos de comprimento fixo, juntas
ligadas). Este módulo põe a carne nele: caixa torácica larga que afina na
cintura, trapézio ligando pescoço e ombros, braços e pernas que afinam para o
punho e o tornozelo, panturrilha, patela, pé com calcanhar e ponta, mão
fechada no cabo ou aberta, e cabeça com crânio, maxilar e rosto (olhos com
branco e pupila, sobrancelha, nariz, boca).

Cada função recebe o material, então serve tanto para pele quanto para a
roupa ou a chapa de armadura que cobre aquela parte. As partes de um mesmo
membro são fundidas com ``Scene.blended`` (união suave), como músculo.
"""
from __future__ import annotations

from dataclasses import dataclass

import numpy as np

from rig import Placer, Skeleton, unit, vec
from sdf import Scene

UP = vec(0, 0, 1)
AHEAD = vec(0, 1, 0)


@dataclass
class Frame:
    """Eixos da cabeça: onde ela está e para onde olha."""
    at: np.ndarray
    fwd: np.ndarray
    up: np.ndarray
    side: np.ndarray   # esquerda do personagem

    def on(self, forward: float, side: float = 0.0, up: float = 0.0) -> np.ndarray:
        return self.at + self.fwd * forward + self.side * side + self.up * up

    def toward(self, forward: float, side: float, up: float, radius: float, center: np.ndarray | None = None) -> np.ndarray:
        """Ponto a ``radius`` do centro, na direção dada (para pousar algo na
        superfície do crânio ou do elmo)."""
        origin = self.at if center is None else center
        return origin + unit(self.fwd * forward + self.side * side + self.up * up) * radius


def head_frame(s: Skeleton, turn: float = 0.6, level: float = 0.0) -> Frame:
    """A cabeça não acompanha toda a torção dos ombros: o olhar fica no alvo
    enquanto o tronco enrola para o golpe. ``level`` (0..1) ergue o rosto de
    quem anda curvado, para ele olhar para a frente e não para o chão."""
    up = unit(s.spine * (1 - level) + UP * level)
    ahead = AHEAD - up * float(AHEAD @ up)
    length = float(np.linalg.norm(ahead))
    fwd = s.forward if length < 0.4 else unit(s.forward * (1 - turn) + ahead / length * turn)
    fwd = unit(fwd - up * float(fwd @ up))
    return Frame(s.head, fwd, up, np.cross(fwd, up))


# --- Tronco ----------------------------------------------------------------------

def torso(scene: Scene, p: Placer, s: Skeleton, material: str, tone: int = 0, chest: float = 2.3, waist: float = 1.5,
          hips: float = 1.9, depth: float = 2.1, breath: float = 0.0, metal: bool = False, belly: str | None = None,
          belly_tone: int | None = None, smooth: float = 0.7) -> None:
    """Caixa torácica, cintura e bacia. ``chest``/``waist``/``hips`` são
    meias-larguras (some ``depth`` para a borda). ``breath`` (-1..1) enche o peito."""
    belly = belly or material
    belly_tone = tone - 1 if belly_tone is None else belly_tone
    swell = 0.22 * breath
    mid = s.pelvis + s.spine * 4.4
    top = s.chest + s.spine * (0.3 + 0.3 * breath)
    with scene.blended(smooth):
        scene.slab(p(mid + s.forward * 0.2), p(top + s.forward * (0.35 + swell)), p(s.side), waist + 0.2, chest + swell,
                   depth + swell, material, tone, metal=metal)
        scene.slab(p(s.pelvis + s.spine * 1.4), p(mid), p(s.side), hips - 0.2, waist, depth - 0.45, belly, belly_tone, metal=metal)
        scene.slab(p(s.pelvis - s.spine * 0.6), p(s.pelvis + s.spine * 1.6), p(s.side), hips, hips, depth - 0.25, belly, belly_tone,
                   metal=metal)


def yoke(scene: Scene, p: Placer, s: Skeleton, material: str, tone: int = 0, radius: float = 1.5, neck: float = 1.25,
         neck_material: str | None = None, neck_tone: int | None = None, breath: float = 0.0) -> None:
    """Trapézio e clavículas: a linha que liga o pescoço aos dois ombros."""
    lift = s.spine * (0.25 * breath)
    base = s.neck - s.spine * 0.9 + lift
    with scene.blended(0.6):
        scene.capsule(p(s.shoulder_l + lift), p(base), radius * 0.85, radius, material, tone)
        scene.capsule(p(s.shoulder_r + lift), p(base), radius * 0.85, radius, material, tone)
    scene.capsule(p(base), p(s.head - s.spine * 1.6), neck * 1.1, neck, neck_material or material,
                  tone - 1 if neck_tone is None else neck_tone)


# --- Membros ---------------------------------------------------------------------

def arm(scene: Scene, p: Placer, shoulder: np.ndarray, elbow: np.ndarray, hand: np.ndarray, upper: str, lower: str,
        tones: tuple[int, int] = (0, -1), upper_r: tuple[float, float] = (1.6, 1.25), lower_r: tuple[float, float] = (1.3, 0.95),
        cap: float = 1.8, metal: tuple[bool, bool] = (False, False), smooth: float = 0.55) -> np.ndarray:
    """Deltoide, braço e antebraço, afinando até o punho. Devolve o punho."""
    wrist = hand - unit(hand - elbow) * 1.0
    with scene.blended(smooth):
        scene.sphere(p(shoulder), cap, upper, tones[0], metal=metal[0])
        scene.capsule(p(shoulder), p(elbow), upper_r[0], upper_r[1], upper, tones[0], metal=metal[0])
        scene.capsule(p(elbow), p(wrist), lower_r[0], lower_r[1], lower, tones[1], metal=metal[1])
    return wrist


def fist(scene: Scene, p: Placer, hand: np.ndarray, grip: np.ndarray, forearm: np.ndarray, material: str, tone: int = 0,
         size: float = 1.0, metal: bool = False) -> None:
    """Mão fechada em volta de um cabo: os quatro dedos empilhados ao longo
    dele e o polegar travando por cima."""
    grip = unit(grip)
    out = forearm - grip * float(forearm @ grip)
    out = unit(out) if float(np.linalg.norm(out)) > 0.2 else unit(np.cross(grip, UP))
    scene.slab(p(hand - grip * 0.8 * size + out * 0.15), p(hand + grip * 0.8 * size + out * 0.15), p(out), 0.5 * size, 0.5 * size,
               0.85 * size, material, tone, priority=True, metal=metal)
    scene.sphere(p(hand + grip * 1.0 * size + out * 0.75 * size), 0.6 * size, material, tone + 1, priority=True, metal=metal)


def open_hand(scene: Scene, p: Placer, wrist: np.ndarray, forearm: np.ndarray, s: Skeleton, sign: float, material: str,
              tone: int = 0, size: float = 1.0, curl: float = 0.5, metal: bool = False) -> None:
    """Mão solta: palma chata, dedos meio dobrados para dentro e o polegar."""
    forearm = unit(forearm)
    inward = unit(-s.side * sign + s.forward * 0.5)
    inward = unit(inward - forearm * float(inward @ forearm))
    thumb = unit(np.cross(forearm, inward)) * sign
    knuckles = wrist + forearm * 1.5 * size
    tips = knuckles + unit(forearm + inward * curl) * 1.3 * size
    scene.slab(p(wrist + forearm * 0.2), p(knuckles), p(thumb), 0.6 * size, 0.75 * size, 0.5 * size, material, tone, metal=metal)
    scene.slab(p(knuckles), p(tips), p(thumb), 0.7 * size, 0.55 * size, 0.42 * size, material, tone - 1, metal=metal)
    scene.capsule(p(wrist + forearm * 0.5 + thumb * 0.7 * size), p(wrist + forearm * 1.5 * size + thumb * 1.15 * size + inward * 0.3),
                  0.42 * size, 0.32 * size, material, tone + 1)


def leg(scene: Scene, p: Placer, hip: np.ndarray, knee: np.ndarray, ankle: np.ndarray, upper: str, lower: str,
        tones: tuple[int, int] = (0, -1), thigh: tuple[float, float] = (2.15, 1.5), shin: tuple[float, float] = (1.35, 0.9),
        calf: float = 1.45, cap: float | None = 0.95, cap_material: str | None = None, cap_tone: int = 0,
        metal: tuple[bool, bool] = (False, False), smooth: float = 0.55) -> np.ndarray:
    """Coxa, patela, canela e panturrilha. Devolve a direção 'frente do joelho'."""
    down = unit(ankle - knee)
    front = AHEAD - down * float(AHEAD @ down)
    front = unit(front) if float(np.linalg.norm(front)) > 0.2 else UP
    with scene.blended(smooth):
        scene.capsule(p(hip), p(knee), thigh[0], thigh[1], upper, tones[0], metal=metal[0])
        scene.capsule(p(knee), p(ankle), shin[0], shin[1], lower, tones[1], metal=metal[1])
        if calf:
            scene.sphere(p(knee + (ankle - knee) * 0.32 - front * 0.55), calf, lower, tones[1], metal=metal[1])
    if cap:
        scene.sphere(p(knee + front * (thigh[1] - cap + 0.45)), cap, cap_material or upper, cap_tone, metal=metal[0])
    return front


def foot(scene: Scene, p: Placer, ankle: np.ndarray, sole: np.ndarray, sign: float, material: str, tone: int = -1,
         length: float = 3.1, width: float = 1.0, pointed: float = 0.75, metal: bool = False, splay: float = 0.28) -> np.ndarray:
    """Pé de verdade: calcanhar atrás do tornozelo, peito do pé e a ponta
    apontando para a frente (um pouco aberta). Devolve a ponta."""
    toe_dir = unit(vec(splay * sign, 1.0, 0.0))
    lift = max(float(sole[2]), 0.0)
    # Pé no ar: a ponta cai, como em qualquer passo.
    toe_dir = unit(toe_dir - UP * min(0.22 * lift, 0.7))
    heel = sole - toe_dir * 0.9 + UP * 0.6
    toe = sole + toe_dir * length + UP * 0.45
    across = unit(np.cross(toe_dir, UP))
    with scene.blended(0.4):
        scene.slab(p(heel), p(toe), p(across), width, width * pointed, 0.6, material, tone, metal=metal)
        scene.capsule(p(ankle), p(sole + toe_dir * 0.9 + UP * 0.8), 0.95, 0.8, material, tone, metal=metal)
    return toe


# --- Cabeça ----------------------------------------------------------------------

def skull(scene: Scene, p: Placer, f: Frame, material: str = "skin", tone: int = 0, size: float = 1.0,
          jaw: str | None = None, jaw_tone: int | None = None) -> None:
    """Crânio e maxilar com queixo: cabeça oval, não bola."""
    with scene.blended(0.5):
        scene.sphere(p(f.on(-0.3, 0, 0.6)), 2.9 * size, material, tone)
        scene.capsule(p(f.on(0.6, 0, -0.9)), p(f.on(1.25 * size, 0, -2.3 * size)), 2.0 * size, 1.2 * size, jaw or material,
                      tone if jaw_tone is None else jaw_tone)


def eye(scene: Scene, p: Placer, f: Frame, sign: float, white: str = "bone", white_tone: int = 2, iris: str = "stone_dark",
        iris_tone: int = -4, spread: float = 1.12, height: float = 0.1, depth: float = 2.5, size: float = 1.0,
        brow: str | None = "stone_dark", brow_tone: int = -3) -> np.ndarray:
    """Olho com o branco e a pupila, e a sobrancelha por cima. Devolve o centro."""
    at = f.on(depth, spread * sign, height)
    # Em pixel art o olho é um pixel claro ao lado de um escuro: o branco
    # largo, a pupila pequena encostada no canto de dentro, a sobrancelha fina.
    scene.capsule(p(at - f.side * 0.5 * size), p(at + f.side * 0.5 * size), 0.55 * size, 0.55 * size, white, white_tone,
                  emissive=True, priority=True)
    scene.sphere(p(at + f.fwd * 0.42 * size - f.side * 0.14 * sign * size), 0.34 * size, iris, iris_tone, emissive=True, priority=True)
    if brow:
        above = at + f.up * 0.95 * size + f.fwd * 0.1
        scene.capsule(p(above - f.side * 0.8 * size), p(above + f.side * 0.8 * size), 0.24 * size, 0.24 * size, brow, brow_tone,
                      emissive=True, priority=True)
    return at


def nose(scene: Scene, p: Placer, f: Frame, material: str = "skin", tone: int = 1, length: float = 1.0) -> None:
    scene.capsule(p(f.on(2.55, 0, 0.1)), p(f.on(2.75 + 0.55 * length, 0, -0.85)), 0.42, 0.5, material, tone, priority=True)


def mouth(scene: Scene, p: Placer, f: Frame, material: str = "gore", tone: int = -3, width: float = 0.75,
          height: float = -1.75, depth: float = 2.45, curve: float = 0.0) -> None:
    """Boca: uma linha escura entre o nariz e o queixo."""
    at = f.on(depth, 0, height)
    scene.capsule(p(at - f.side * width + f.up * curve), p(at), 0.3, 0.3, material, tone, emissive=True, priority=True)
    scene.capsule(p(at), p(at + f.side * width + f.up * curve), 0.3, 0.3, material, tone, emissive=True, priority=True)


def grips(s: Skeleton, hand: np.ndarray, reach: float = 6.0) -> bool:
    """A mão está no cabo da arma? (a direita sempre; a esquerda quando encosta nele)."""
    offset = hand - s.hand_r
    return float(np.linalg.norm(np.cross(offset, s.weapon))) < 1.7 and abs(float(offset @ s.weapon)) < reach


# --- Estilo chibi ------------------------------------------------------------------
# Cabeça grande, olhos grandes de anime, cabelo em mechas, mãos e pés graúdos.

#: Raio da cabeça chibi, em unidades (o corpo todo tem umas duas cabeças e meia).
CHIBI_HEAD = 4.9


def chibi_head(scene: Scene, p: Placer, f: Frame, skin: str = "fair", tone: int = 0, radius: float = CHIBI_HEAD) -> None:
    """Cabeça redonda com as bochechas cheias e o queixo pequeno."""
    with scene.blended(0.6):
        scene.sphere(p(f.on(0, 0, 0.3)), radius, skin, tone)
        scene.capsule(p(f.on(0.5, -1.3, -1.6)), p(f.on(0.5, 1.3, -1.6)), radius * 0.66, radius * 0.66, skin, tone)
        scene.sphere(p(f.on(1.2, 0, -3.0)), radius * 0.42, skin, tone)


def anime_eye(scene: Scene, p: Placer, f: Frame, sign: float, iris: str = "crimson", radius: float = CHIBI_HEAD,
              size: float = 1.0, spread: float = 0.42, height: float = -0.2, white: str = "ash", stern: float = 0.25,
              lash: str = "stone_dark", closed: bool = False) -> np.ndarray:
    """Olho grande de anime: cílio grosso em cima, branco, íris colorida com a
    parte de cima mais escura e o brilho. ``stern`` inclina a sobrancelha."""
    c = f.toward(1.0, spread * sign, height, radius + 0.1)
    up, out, fwd = f.up, f.side * sign, f.fwd
    if closed:
        scene.capsule(p(c - out * 0.8 * size), p(c + out * 0.8 * size), 0.34 * size, 0.34 * size, lash, -4, emissive=True, priority=True)
        return c
    scene.capsule(p(c - up * 0.6 * size), p(c + up * 0.55 * size), 0.85 * size, 0.85 * size, white, 2, emissive=True, priority=True)
    core = c - out * 0.12 * size + fwd * 0.3
    scene.capsule(p(core - up * 0.55 * size), p(core + up * 0.35 * size), 0.66 * size, 0.66 * size, iris, 0, emissive=True, priority=True)
    scene.sphere(p(core + up * 0.4 * size + fwd * 0.3), 0.56 * size, iris, -3, emissive=True, priority=True)
    scene.sphere(p(core + up * 0.55 * size + out * 0.3 * size + fwd * 0.75), 0.32 * size, white, 2, emissive=True, priority=True)
    top = c + up * 1.25 * size + fwd * 0.45
    scene.capsule(p(top - out * 0.9 * size + up * 0.05), p(top + out * 0.95 * size - up * 0.3 * size), 0.28 * size, 0.24 * size,
                  lash, -4, emissive=True, priority=True)
    brow = c + up * 2.0 * size + fwd * 0.3
    scene.capsule(p(brow - out * 0.6 * size - up * stern * size), p(brow + out * 0.7 * size + up * stern * 0.6 * size), 0.15 * size,
                  0.15 * size, lash, -2, emissive=True, priority=True)
    return c


def chibi_mouth(scene: Scene, p: Placer, f: Frame, radius: float = CHIBI_HEAD, width: float = 0.5, height: float = -0.62,
                material: str = "gore", tone: int = -2) -> None:
    at = f.toward(1.0, 0, height, radius * 0.93)
    scene.capsule(p(at - f.side * width), p(at + f.side * width), 0.26, 0.26, material, tone, emissive=True, priority=True)


def hair(scene: Scene, p: Placer, f: Frame, material: str, radius: float = CHIBI_HEAD, tone: int = 0,
         bangs: tuple = ((-0.55, 3.0, -0.25), (-0.18, 3.4, 0.1), (0.2, 3.2, -0.1), (0.58, 2.8, 0.3)),
         spikes: tuple = (), volume: float = 0.5) -> None:
    """Cabelo em mechas: a massa que cobre o alto e a nuca, a franja caindo na
    testa (lado, comprimento, inclinação) e as pontas espetadas (lado, cima,
    trás, comprimento)."""
    with scene.blended(0.45):
        scene.sphere(p(f.on(-1.5, 0, 0.9)), radius + volume, material, tone)
        scene.sphere(p(f.on(-0.9, 0, 1.7)), radius + volume * 0.3, material, tone + 1)
    hairline = radius + volume * 0.3
    for index, (side, length, lean) in enumerate(bangs):
        root = f.toward(0.45, side, 0.95, hairline)
        tip = f.toward(1.0, side + lean * 0.3, 0.9 - length * 0.17, radius + 0.6)
        scene.capsule(p(root), p(tip), 1.75, 0.3, material, tone + (1 if index % 2 else 0), priority=True)
    for index, (side, up, back, length) in enumerate(spikes):
        root = f.toward(-back, side, up, radius * 0.75)
        tip = f.toward(-back, side, up, radius + volume + length) - f.up * 0.3 * length
        scene.capsule(p(root), p(tip), 2.3, 0.25, material, tone + (1 if index % 2 else -1))


def chibi_arm(scene: Scene, p: Placer, shoulder: np.ndarray, elbow: np.ndarray, hand: np.ndarray, upper: str, lower: str,
              tones: tuple[int, int] = (0, 0), radius: tuple[float, float, float] = (1.35, 1.25, 1.5),
              metal: tuple[bool, bool] = (False, False)) -> np.ndarray:
    """Braço curto que engrossa no antebraço (luva ou manopla graúda). Devolve o punho."""
    wrist = hand - unit(hand - elbow) * 0.6
    with scene.blended(0.5):
        scene.capsule(p(shoulder), p(elbow), radius[0], radius[1], upper, tones[0], metal=metal[0])
        scene.capsule(p(elbow), p(wrist), radius[1], radius[2], lower, tones[1], metal=metal[1])
    return wrist


def mitt(scene: Scene, p: Placer, hand: np.ndarray, forearm: np.ndarray, material: str, tone: int = 0, size: float = 1.35,
         grip: np.ndarray | None = None, metal: bool = False) -> None:
    """Mão chibi: graúda e arredondada, com o polegar. Com ``grip`` ela fecha no cabo."""
    forearm = unit(forearm)
    scene.sphere(p(hand + forearm * 0.2), size, material, tone, metal=metal)
    axis = unit(grip) if grip is not None else unit(np.cross(forearm, UP) + forearm * 0.3)
    scene.sphere(p(hand + axis * size * 0.75 + forearm * 0.3), size * 0.5, material, tone + 1, priority=True, metal=metal)


def chibi_leg(scene: Scene, p: Placer, hip: np.ndarray, knee: np.ndarray, ankle: np.ndarray, sole: np.ndarray, sign: float,
              upper: str, lower: str, tones: tuple[int, int] = (0, 0), thigh: float = 1.7, boot: float = 1.75,
              metal: tuple[bool, bool] = (False, False), toe: float = 2.3) -> np.ndarray:
    """Perna curta com a bota graúda: coxa, cano que alarga e o pé redondo. Devolve a ponta do pé."""
    toe_dir = unit(vec(0.3 * sign, 1.0, 0.0) - UP * min(0.25 * max(float(sole[2]), 0.0), 0.7))
    tip = sole + toe_dir * toe + UP * 0.9
    with scene.blended(0.5):
        scene.capsule(p(hip), p(knee), thigh, thigh * 0.85, upper, tones[0], metal=metal[0])
        scene.capsule(p(knee), p(ankle), boot * 0.85, boot, lower, tones[1], metal=metal[1])
        scene.capsule(p(sole + UP * 1.0 - toe_dir * 0.4), p(tip), boot * 0.85, boot * 0.72, lower, tones[1] - 1, metal=metal[1])
    return tip
