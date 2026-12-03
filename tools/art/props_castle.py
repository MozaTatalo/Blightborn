"""Peças do castelo tomado (o Refúgio): muralha com ameias, torre de menagem,
capela, torre do portão, e o que os sobreviventes ergueram por dentro
(bancas, barracas, carroça, mural da região, farol, sino, estandarte).

Mesmas convenções de side.py: perfil chapado, luz de cima e da esquerda.
"""
from __future__ import annotations

import numpy as np

from common import fbm, hash2, value_noise
from props_masonry import COURSE, MODULE, WALL_HEIGHTS, crack, masonry, moss
from side import Sprite, capsule, ellipse, rect, roundness

#: Altura e largura de um merlão (dente da ameia) e do vão entre dois.
MERLON_H, MERLON_W, MERLON_GAP = 10, 10, 6


def _merlons(sprite: Sprite, base: int, seed: int, broken: float = 0.0) -> np.ndarray:
    """Máscara das ameias a partir da linha ``base``; ``broken`` = fração caída."""
    slot = (sprite.col + 3) % (MERLON_W + MERLON_GAP)
    index = (sprite.col + 3) // (MERLON_W + MERLON_GAP)
    standing = hash2(index, seed, 41) >= broken
    return (slot < MERLON_W) & standing & (sprite.row >= base) & (sprite.row < base + MERLON_H)


def _cap(sprite: Sprite, body: np.ndarray, height: int) -> None:
    """Laje clara por cima do muro, com a sombra do beiral."""
    cap = (sprite.row >= height - 5) & (sprite.row < height) & body
    sprite.paint(cap, "stone", 4, bevel=0)
    sprite.shade(cap & (sprite.row == height - 1), 1)
    sprite.shade(cap & (sprite.row == height - 5), -2)
    sprite.shade(body & (sprite.row < height - 5) & (sprite.row >= height - 8), -1)


def _lit_window(sprite: Sprite, cx: float, y0: float, y1: float, half: float = 3.0, lit: bool = True) -> None:
    """Janela de arco apontado: moldura, e por dentro fogo aceso ou breu."""
    frame = rect(sprite, cx - half - 2, cx + half + 2, y0 - 2, y1) | ellipse(sprite, cx, y1, half + 2, half + 3)
    sprite.far[frame] = False
    sprite.paint(frame, "stone", 4)
    hole = rect(sprite, cx - half, cx + half, y0, y1) | ellipse(sprite, cx, y1, half, half + 1)
    if lit:
        glow = np.clip(np.round(5 - np.abs(sprite.Y - (y0 + 4)) / 5 - np.abs(sprite.X - cx) / 3), 2, 5).astype(np.int16)
        sprite.paint(hole, "fire", glow, bevel=0)
        sprite.paint(hole & (np.abs(sprite.X - cx) < 0.6), "iron", 1, bevel=0)  # mainel
        sprite.paint(hole & (sprite.row == int((y0 + y1) / 2)), "iron", 1, bevel=0)
    else:
        sprite.paint(hole, "stone_dark", 0, bevel=0)
        sprite.paint(hole & (sprite.X < cx - half + 1), "stone_dark", 2, bevel=0)


def _tatter(sprite: Sprite, x0: float, x1: float, top: float, length: float, seed: int, ramp: str = "crimson") -> np.ndarray:
    """Pano pendurado, roído embaixo."""
    hem = top - length + hash2(sprite.col // 2, seed, 5) * length * 0.35
    cloth = (sprite.X >= x0) & (sprite.X < x1) & (sprite.Y < top) & (sprite.Y >= hem)
    fold = (np.sin((sprite.X - x0) * 1.3) > 0.5).astype(np.int16)
    sprite.far[cloth] = False
    sprite.paint(cloth, ramp, 3 - fold + (sprite.X < (x0 + x1) / 2).astype(np.int16), bevel=0)
    sprite.shade(cloth & (sprite.Y >= top - 2), -1)
    return cloth


# --- Plano do fundo -----------------------------------------------------------------

def rampart(variant: int) -> Sprite:
    """Muralha inteira com ameias. Variante 1: janela acesa; 2: pilastra; 3: ameia caída e pano."""
    height = WALL_HEIGHTS["full"]
    seed = 110 + variant
    sprite = Sprite(MODULE, height + MERLON_H + 4)
    body = sprite.row < height
    masonry(sprite, body, seed)
    _cap(sprite, body, height)
    teeth = _merlons(sprite, height, seed, 0.5 if variant == 3 else 0.0)
    masonry(sprite, teeth, seed + 1)
    sprite.shade(teeth & (sprite.row == height + MERLON_H - 1), 1)
    sprite.shade(body & (sprite.row < 12), -1)
    sprite.shade(body & (sprite.row == 11), 2)
    if variant == 2:
        sprite.shade(body & (np.abs(sprite.X) < 6), 1)
        sprite.shade(body & (sprite.X >= 6) & (sprite.X < 9), -2)
    moss(sprite, body, seed, 0.7 if variant != 1 else 0.4, np.full(sprite.col.shape, height))
    sprite.push_back()
    if variant == 1:
        _lit_window(sprite, 0, 58, 74)
    if variant == 3:
        _tatter(sprite, -6, 6, height - 6, 44, seed)
    if variant == 0:
        crack(sprite, body, seed, start=(4.0, float(height) - 8))
    return sprite


def keep(seed: int = 140) -> Sprite:
    """A torre de menagem: o coração do castelo, com portão trancado, janelas
    acesas e o campanário aberto no alto."""
    width, height = 176, 188
    sprite = Sprite(width + 16, height + 44)
    half = width / 2
    # Corpo, com o canto de cima à direita arruinado.
    ruin = height - np.clip((sprite.X - 44) * 0.9, 0, 40) * (fbm(sprite.col, 0, 9, 0, seed) > 0.25)
    ruin = np.floor(ruin / COURSE) * COURSE
    body = (np.abs(sprite.X) < half) & (sprite.row < ruin)
    masonry(sprite, body, seed, holes=0.03)
    whole = body & (sprite.X < 44)
    _cap(sprite, whole, height)
    teeth = _merlons(sprite, height, seed) & (np.abs(sprite.X) < half) & (sprite.X < 40)
    masonry(sprite, teeth, seed + 1)
    # Contrafortes nos cantos e cinta a meia altura.
    for side in (-1, 1):
        buttress = (np.abs(sprite.X - side * (half - 7)) < 9) & (sprite.row < np.minimum(ruin, 150 - (sprite.row > 120) * 0))
        buttress &= sprite.row < 132 - np.abs(sprite.X - side * (half - 7)) * 0
        sprite.shade(buttress & body, 1)
        sprite.shade(body & (np.abs(sprite.X - side * (half - 17)) < 1.5) & (sprite.row < 132), -2)
    belt = body & (sprite.row >= 96) & (sprite.row < 101)
    sprite.paint(belt, "stone", 4, bevel=0)
    sprite.shade(belt & (sprite.row == 96), -2)
    sprite.shade(body & (sprite.row < 14), -1)
    sprite.shade(body & (sprite.row == 13), 2)
    moss(sprite, body, seed, 0.9, ruin)
    crack(sprite, body, seed, start=(58.0, 150.0), length=70)
    crack(sprite, body, seed + 3, start=(-60.0, 92.0), length=40)

    # Campanário: arco aberto no alto, com o céu por trás e o sino.
    belfry = (np.abs(sprite.X + 10) < 22) & (sprite.row >= height) & (sprite.row < height + 34)
    masonry(sprite, belfry, seed + 2)
    roof = sprite.polygon([(-36, height + 34), (16, height + 34), (-10, height + 44)])
    sprite.paint(roof, "stone_dark", 3, bevel=0)
    arch = (rect(sprite, -20, 0, height + 4, height + 20) | ellipse(sprite, -10, height + 20, 10, 9))
    sprite.cut(arch)
    sprite.push_back()
    bell = (ellipse(sprite, -10, height + 16, 6, 8) & (sprite.Y > height + 10)) | rect(sprite, -17, -3, height + 8, height + 11)
    sprite.paint(bell, "gold", 2 + roundness(sprite, -10, 7, 1.2), bevel=0)
    sprite.paint(rect(sprite, -11, -9, height + 4, height + 8), "iron", 2, bevel=0)  # badalo
    sprite.paint(rect(sprite, -11, -9, height + 23, height + 29), "wood", 2, bevel=0)  # canga

    # Portão: folhas de madeira trancadas e pregadas com tábuas.
    spring, radius = 44.0, 22.0
    distance = np.hypot(sprite.X, np.maximum(sprite.Y - spring, 0.0))
    opening = (distance < radius) & (sprite.row >= 0)
    frame = (distance < radius + 7) & ~opening
    sprite.far[frame | opening] = False
    angle = np.arctan2(sprite.Y - spring, sprite.X)
    stone_index = np.where(sprite.Y >= spring, np.floor(angle / np.pi * 9), -1 - sprite.row // 11)
    sprite.paint(frame, "stone", 4 + np.round((hash2(stone_index.astype(np.int64), 3, seed) - 0.5) * 2).astype(np.int16), bevel=0)
    sprite.paint(frame & np.where(sprite.Y >= spring, np.abs((angle / np.pi * 9) % 1.0 - 0.5) > 0.43, sprite.row % 11 == 0), "stone_dark", 1, bevel=0)
    plank = (sprite.col % 5 == 0).astype(np.int16)
    sprite.paint(opening, "wood", 2 - plank + (hash2(sprite.col // 5, sprite.row // 9, seed) > 0.6).astype(np.int16), bevel=0)
    sprite.paint(opening & (np.abs(sprite.X) < 0.8), "stone_dark", 0, bevel=0)  # fresta entre as folhas
    for y in (10, 34, 52):  # ferragens
        sprite.paint(opening & (sprite.row >= y) & (sprite.row < y + 3), "iron", 3, bevel=0)
        sprite.paint(opening & (sprite.row == y + 1) & (sprite.col % 6 == 2), "iron", 6, bevel=0)
    for (x0, y0), (x1, y1) in (((-20, 18), (20, 30)), ((-19, 46), (19, 40))):  # tábuas pregadas de través
        board = capsule(sprite, (x0, y0), (x1, y1), 2.2) & opening
        sprite.paint(board, "wood", 4)
    sprite.shade(opening & (distance > radius - 3), -1)

    # Janelas: duas fileiras, a maioria às escuras.
    for cx, y0, lit in ((-58, 60, True), (58, 60, False), (-58, 122, False), (-22, 128, True), (22, 128, False), (56, 118, False)):
        if body[sprite.height - 1 - int(y0 + 20), int(cx + sprite.width / 2)]:
            _lit_window(sprite, cx, y0, y0 + 16, 3.0, lit)
    # Estandartes velhos ladeando o portão.
    for cx, length, ramp in ((-36, 46, "crimson"), (36, 30, "crimson")):
        sprite.paint(rect(sprite, cx - 8, cx + 8, 86, 88), "iron", 3, bevel=0)
        cloth = _tatter(sprite, cx - 6, cx + 6, 86, length, seed + int(cx))
        sprite.paint(cloth & (np.abs(sprite.X - cx) < 1.5) & (sprite.Y > 70) & (sprite.Y < 80), "gold", 3, bevel=0)
        sprite.paint(cloth & (np.abs(sprite.Y - 76) < 1.2) & (np.abs(sprite.X - cx) < 3.5), "gold", 3, bevel=0)
    return sprite


def chapel_wall(seed: int = 150) -> Sprite:
    """Empena da capela: janelão gótico de vitral partido e a cruz no cume."""
    width, eave, peak = 96, 112, 150
    sprite = Sprite(width, peak + 16)
    roofline = peak - np.abs(sprite.X) * (peak - eave) / (width / 2)
    bite = (fbm(sprite.col, 3, 7, 0, seed) > 0.62) & (sprite.X > 8)
    body = (sprite.Y < roofline - np.where(bite, 12, 0))
    masonry(sprite, body, seed, holes=0.04)
    coping = body & (sprite.Y >= roofline - 4)
    sprite.paint(coping, "stone", 4, bevel=0)
    sprite.shade(body & (sprite.row < 12), -1)
    moss(sprite, body, seed, 0.8, roofline)
    sprite.push_back()
    # Janelão: dois lancetes e a rosácea.
    spring, radius = 74.0, 20.0
    distance = np.hypot(sprite.X, np.maximum(sprite.Y - spring, 0.0) * 0.8)
    opening = (distance < radius) & (sprite.Y > 34)
    frame = ((distance < radius + 4) & (sprite.Y > 30)) & ~opening
    sprite.far[frame | opening] = False
    sprite.paint(frame, "stone", 4)
    sprite.paint(opening, "midnight", 1, bevel=0)
    # Cacos de vitral que ficaram presos ao chumbo.
    pane = (hash2(sprite.col // 5, sprite.row // 6, seed) * 6).astype(np.int64)
    kept = opening & (fbm(sprite.col, sprite.row, 12, 0, seed + 2) > 0.48)
    for index, ramp in enumerate(("crimson", "teal", "gold", "violet")):
        sprite.paint(kept & (pane == index), ramp, 3 + ((sprite.col + sprite.row) % 3 == 0).astype(np.int16), bevel=0)
    lead = opening & ((sprite.col % 5 == 0) | (sprite.row % 6 == 0)) & kept
    sprite.paint(lead, "iron", 1, bevel=0)
    mullion = opening & ((np.abs(sprite.X) < 1.5) & (sprite.Y < spring + 6))
    sprite.paint(mullion, "stone", 4, bevel=0)
    rose = (np.abs(np.hypot(sprite.X, sprite.Y - (spring + 10)) - 7) < 1.2) & opening
    sprite.paint(rose, "stone", 4, bevel=0)
    # Cruz no cume.
    cross = rect(sprite, -1.5, 1.5, peak - 2, peak + 14) | rect(sprite, -5, 5, peak + 6, peak + 9)
    sprite.paint(cross, "iron", 3)
    return sprite


def gate_tower(seed: int = 160) -> Sprite:
    """Torre do portão (ponta direita): fica na frente dos atores; quem sai
    para a estrada some pela passagem escura ao pé dela."""
    width, height = 80, 236
    sprite = Sprite(width, height + MERLON_H + 2)
    body = sprite.row < height
    masonry(sprite, body, seed, base=3, course=16, brick=32, holes=0.0)
    sprite.shade(body, roundness(sprite, 0, width / 2, 1.0))
    teeth = _merlons(sprite, height, seed)
    masonry(sprite, teeth, seed + 1)
    for y in (100, 180):
        band = body & (sprite.row >= y) & (sprite.row < y + 6)
        sprite.paint(band, "stone", 4, bevel=0)
        sprite.shade(band & (sprite.row == y), -2)
    # A passagem: um arco na face esquerda, breu por dentro.
    spring, reach = 54.0, 30.0
    left = -width / 2
    distance = np.hypot((sprite.X - left) / reach * 26, np.maximum(sprite.Y - spring, 0.0))
    opening = (distance < 26) & (sprite.X < left + reach)
    frame = (distance < 33) & ~opening & (sprite.X < left + reach + 8)
    sprite.paint(frame, "stone", 5, bevel=0)
    sprite.paint(frame & (sprite.row % 10 == 0), "stone_dark", 1, bevel=0)
    depth = np.clip(np.round((left + reach - sprite.X) / 10), 0, 2).astype(np.int16)
    sprite.paint(opening, "stone_dark", depth, bevel=0)
    # Grade levantada: as pontas aparecem no alto do vão.
    teeth_y = spring + 12
    grate = opening & (sprite.Y > teeth_y - np.where(sprite.col % 6 == 2, 8, 0)) & ((sprite.col % 6 == 2) | (sprite.Y > teeth_y + 4) & (sprite.row % 6 == 0))
    sprite.paint(grate, "iron", 4, bevel=0)
    # Seteira e tocha (a chama é do jogo).
    sprite.paint(rect(sprite, 8, 14, 132, 158), "stone", 5)
    sprite.paint(rect(sprite, 10, 12, 134, 156), "stone_dark", 0, bevel=0)
    moss(sprite, body, seed, 0.6)
    sprite.shade(body & (sprite.col >= width - 2), -2)
    return sprite


# --- O que os sobreviventes ergueram ------------------------------------------------

def stall(kind: int) -> Sprite:
    """Banca de lojista: esteios, toldo listrado e balcão. 0 = frascos e ervas,
    1 = ferro e armas, 2 = sacas e panos."""
    seed = 170 + kind
    cloth = ("teal", "crimson", "gold")[kind]
    sprite = Sprite(92, 76)
    for x in (-36, 34):
        sprite.paint(rect(sprite, x, x + 3, 0, 58), "wood", 3)
    sprite.paint(rect(sprite, -37, 38, 30, 32), "wood", 2, bevel=0)  # travessa do fundo
    # Fundo de lona atrás do balcão.
    back = rect(sprite, -33, 34, 22, 52)
    sprite.paint(back, "rags", 1 + (hash2(sprite.col // 7, 0, seed) > 0.5).astype(np.int16), bevel=0)
    # Balcão de tábuas.
    counter = rect(sprite, -40, 41, 0, 22)
    plank = (sprite.row % 6 == 0).astype(np.int16)
    sprite.paint(counter, "wood", 3 - plank + (hash2(sprite.col // 9, sprite.row // 6, seed) > 0.6).astype(np.int16))
    sprite.paint(rect(sprite, -42, 43, 22, 25), "wood", 5)
    sprite.shade(counter & (sprite.row >= 19), -1)
    # Mercadoria.
    if kind == 0:
        for index, x in enumerate((-30, -22, -13, 2, 12, 24)):
            tall = 5 + int(hash2(index, seed, 1) * 5)
            ramp = ("teal", "gore", "pustule", "bone", "violet", "teal")[index]
            sprite.paint(rect(sprite, x, x + 4, 25, 25 + tall), ramp, 3 + (sprite.X < x + 2).astype(np.int16), bevel=0)
            sprite.paint(rect(sprite, x + 1, x + 3, 25 + tall, 27 + tall), "wood", 5, bevel=0)  # rolha
        for x in (-26, -14, 6, 20):  # ervas penduradas a secar
            sprite.paint(rect(sprite, x, x + 1, 44, 54), "leather", 3, bevel=0)
            sprite.paint(ellipse(sprite, x + 0.5, 42, 2.4, 4.5), "moss", 3 + (hash2(x, seed, 3) > 0.5), bevel=1)
    elif kind == 1:
        sprite.paint(rect(sprite, -30, 30, 44, 46), "wood", 4, bevel=0)  # cabide
        for x in (-24, -12, 0):  # lâminas penduradas
            sprite.paint(rect(sprite, x, x + 2, 28, 44), "steel", 4, bevel=0)
            sprite.paint(rect(sprite, x, x + 1, 28, 44), "steel", 5, bevel=0)
            sprite.paint(rect(sprite, x - 2, x + 4, 42, 44), "iron", 4, bevel=0)
        shield = ellipse(sprite, 20, 38, 8, 9)
        sprite.paint(shield, "iron", 3 + roundness(sprite, 20, 8, 1.4))
        sprite.paint(shield & (np.abs(sprite.X - 20) < 1), "steel", 3, bevel=0)
        sprite.paint(ellipse(sprite, 20, 38, 2, 2), "steel", 5)
        helm = ellipse(sprite, -30, 28, 5, 5) & (sprite.Y >= 25)
        sprite.paint(helm, "steel", 3 + roundness(sprite, -30, 5, 1.2))
        sprite.paint(rect(sprite, -6, 8, 25, 27), "steel", 4, bevel=0)  # adaga deitada
    else:
        for index, x in enumerate((-28, -10, 10, 26)):
            sack = ellipse(sprite, x, 30, 8, 7) & (sprite.Y >= 25)
            sprite.paint(sack, "rags", 4 + roundness(sprite, x, 8, 1.2) - index % 2)
            sprite.paint(rect(sprite, x - 1, x + 1, 35, 38), "leather", 4, bevel=0)
        sprite.paint(rect(sprite, -34, -22, 44, 50), "scarf", 2, bevel=1)  # panos dobrados no alto
        sprite.paint(rect(sprite, 12, 30, 44, 49), "midnight", 3, bevel=1)
    # Toldo: caído para a frente, listrado, com a barra recortada.
    awning = sprite.polygon([(-44, 54), (45, 54), (41, 70), (-40, 70)])
    stripe = ((sprite.col // 8) % 2 == 0)
    sprite.paint(awning & stripe, cloth, 3 + (sprite.Y > 62).astype(np.int16))
    sprite.paint(awning & ~stripe, "rags", 5 + (sprite.Y > 62).astype(np.int16), bevel=0)
    scallop = (sprite.Y < 54) & (sprite.Y >= 49 + np.abs((sprite.col % 8) - 3.5) * 0.9) & (np.abs(sprite.X) < 44)
    sprite.paint(scallop & stripe, cloth, 2, bevel=0)
    sprite.paint(scallop & ~stripe, "rags", 4, bevel=0)
    sprite.shade(awning & (sprite.Y < 56), -1)
    for cx, cy in ((-20, 62), (22, 58)):  # remendos
        sprite.paint(rect(sprite, cx - 3, cx + 3, cy - 2, cy + 3) & awning, "leather", 3)
    # Lanterna pendurada na ponta.
    sprite.paint(rect(sprite, 38, 39, 40, 49), "iron", 3, bevel=0)
    sprite.paint(rect(sprite, 36, 41, 34, 40), "iron", 3)
    sprite.paint(rect(sprite, 37, 40, 35, 39), "fire", 5, bevel=0)
    sprite.speckle(seed, 0.1)
    return sprite


def pavilion(seed: int = 180) -> Sprite:
    """Barraca grande, redonda, de um senhor que já morreu: listras desbotadas."""
    sprite = Sprite(112, 100)
    wall = (np.abs(sprite.X) < 40 + (sprite.Y < 4) * 2) & (sprite.Y < 44)
    stripe = ((sprite.col // 10) % 2 == 0)
    sag = (value_noise(sprite.col, sprite.row, 9, 0, seed) > 0.62).astype(np.int16)
    sprite.paint(wall & stripe, "crimson", 2 + roundness(sprite, 0, 40, 1.4) - sag, bevel=0)
    sprite.paint(wall & ~stripe, "rags", 4 + roundness(sprite, 0, 40, 1.4) - sag, bevel=0)
    roof = sprite.polygon([(-46, 44), (46, 44), (2, 84), (-2, 84)])
    sprite.paint(roof & stripe, "crimson", 3 + (sprite.X < 0).astype(np.int16) - sag)
    sprite.paint(roof & ~stripe, "rags", 5 + (sprite.X < 0).astype(np.int16) - sag, bevel=0)
    fringe = (sprite.Y < 44) & (sprite.Y >= 40 + np.abs((sprite.col % 6) - 2.5)) & (np.abs(sprite.X) < 46)
    sprite.paint(fringe, "gold", 2, bevel=0)
    sprite.shade(wall & (sprite.Y >= 36), -1)
    mouth = sprite.polygon([(-10, 0), (0, 36), (10, 0)])
    sprite.paint(mouth, "stone_dark", 0, bevel=0)
    sprite.paint(sprite.polygon([(0, 36), (10, 0), (18, 0), (13, 14)]), "rags", 5)
    sprite.paint(rect(sprite, -1, 1, 84, 96), "wood", 3, bevel=0)
    pennant = sprite.polygon([(1, 96), (1, 88), (14, 92)])
    sprite.paint(pennant, "crimson", 4)
    for cx, cy in ((-26, 20), (24, 28), (-14, 60)):
        sprite.paint(rect(sprite, cx - 4, cx + 4, cy - 3, cy + 4) & (wall | roof), "leather", 3)
    sprite.speckle(seed, 0.14)
    return sprite


def lean_to(seed: int = 185) -> Sprite:
    """Abrigo de lona encostado no muro, com alguém dormindo debaixo."""
    sprite = Sprite(84, 52)
    for x, top in ((-36, 46), (33, 26)):
        sprite.paint(rect(sprite, x, x + 3, 0, top), "wood", 3)
    canvas = sprite.polygon([(-40, 46), (-38, 50), (40, 28), (38, 24)])
    sprite.paint(canvas, "rags", 4)
    drape = sprite.polygon([(-40, 46), (-30, 43), (-30, 18), (-40, 14)])
    sprite.paint(drape, "rags", 3 - (hash2(sprite.col // 3, 0, seed) > 0.5).astype(np.int16))
    sprite.paint(rect(sprite, -24, 16, 0, 5), "rags", 2)  # quem dorme, debaixo do cobertor
    sprite.paint(ellipse(sprite, -8, 5, 14, 4) & (sprite.Y > 2), "leather", 2)
    sprite.paint(ellipse(sprite, 18, 5, 3.5, 3.5), "rags", 4)
    sprite.paint(rect(sprite, 24, 30, 0, 9), "wood", 3)  # caneca e trouxa
    sprite.speckle(seed, 0.16)
    return sprite


def cart(seed: int = 190) -> Sprite:
    """Carroça de mão carregada de sacas, com o varal apoiado no chão."""
    sprite = Sprite(86, 50)
    bed = sprite.polygon([(-30, 16), (26, 16), (28, 30), (-32, 30)])
    plank = (sprite.row % 5 == 1).astype(np.int16)
    sprite.paint(bed, "wood", 3 - plank)
    sprite.paint(capsule(sprite, (26, 20), (41, 1), 1.4), "wood", 4)  # varal
    for index, (x, y) in enumerate(((-20, 35), (-4, 36), (12, 35), (-12, 43), (4, 43))):
        sack = ellipse(sprite, x, y, 9, 6)
        sprite.paint(sack, "rags", 3 + index % 2 + roundness(sprite, x, 9, 1.0))
    sprite.paint(capsule(sprite, (-30, 40), (22, 33), 0.6), "leather", 2, bevel=0)  # corda
    wheel = ellipse(sprite, -8, 11, 11, 11)
    rim = wheel & ~ellipse(sprite, -8, 11, 8.5, 8.5)
    sprite.paint(rim, "wood", 4)
    angle = np.arctan2(sprite.Y - 11, sprite.X + 8)
    spoke = wheel & ~rim & (np.abs(((angle / np.pi * 4) % 1.0) - 0.5) > 0.4)
    sprite.paint(spoke, "wood", 3, bevel=0)
    sprite.paint(ellipse(sprite, -8, 11, 2.4, 2.4), "iron", 4)
    sprite.speckle(seed, 0.12)
    return sprite


def sacks(seed: int = 192) -> Sprite:
    sprite = Sprite(40, 26)
    for index, (x, y, rx) in enumerate(((-9, 6, 9), (8, 6, 9), (0, 16, 8))):
        sack = ellipse(sprite, x, y, rx, 7) & (sprite.Y > 0)
        sprite.paint(sack, "rags", 3 + index % 2 + roundness(sprite, x, rx, 1.2))
        sprite.paint(rect(sprite, x - 1, x + 1, y + 6, y + 9), "leather", 4, bevel=0)
    sprite.speckle(seed, 0.14)
    return sprite


def cauldron(seed: int = 194) -> Sprite:
    """Panelão no tripé, sobre brasa: o caldo ralo de todo dia."""
    sprite = Sprite(40, 50)
    for foot in (-15.0, 15.0):
        sprite.paint(capsule(sprite, (foot, 0.5), (0, 44), 1.0), "iron", 4 if foot < 0 else 3)
    sprite.paint(rect(sprite, 0, 1, 26, 44), "iron", 4, bevel=0)  # corrente
    pot = ellipse(sprite, 0, 17, 10, 9) & (sprite.Y < 24)
    sprite.paint(pot, "iron", 2 + roundness(sprite, 0, 10, 1.6))
    sprite.paint(rect(sprite, -11, 11, 23, 26), "iron", 4)
    sprite.paint(rect(sprite, -8, 8, 24, 25), "bone", 2, bevel=0)  # caldo
    ember = (np.abs(sprite.X) < 9) & (sprite.Y < 5) & (hash2(sprite.col, sprite.row, seed) < 0.6)
    sprite.paint(ember, "fire", 2 + (hash2(sprite.col, sprite.row, seed + 1) * 4).astype(np.int16), bevel=0)
    for x in (-10, 9):
        sprite.paint(ellipse(sprite, x, 2, 3, 2.4) & (sprite.Y > 0), "stone", 3)
    return sprite


def laundry(seed: int = 196) -> Sprite:
    """Varal: dois paus, uma corda e a roupa de quem ainda tem roupa."""
    sprite = Sprite(96, 60)
    for x in (-44, 42):
        sprite.paint(rect(sprite, x, x + 2, 0, 54), "wood", 3)
    line = 50 - 6 * (1 - (sprite.X / 43) ** 2)
    sprite.paint((np.abs(sprite.Y - line) < 0.6) & (np.abs(sprite.X) < 43), "leather", 4, bevel=0)
    for index, (x, w, length, ramp) in enumerate(((-32, 12, 20, "rags"), (-14, 9, 26, "scarf"), (2, 14, 16, "bone"), (22, 10, 22, "midnight"))):
        top = 50 - 6 * (1 - ((x + w / 2) / 43) ** 2)
        hem = top - length + hash2(sprite.col // 2, seed, index) * 4
        cloth = (sprite.X >= x) & (sprite.X < x + w) & (sprite.Y < top) & (sprite.Y >= hem)
        fold = (np.sin((sprite.X - x) * 1.1) > 0.6).astype(np.int16)
        sprite.paint(cloth, ramp, 3 - fold + (ramp == "bone") * -1)
    return sprite


def table(seed: int = 198) -> Sprite:
    """Mesa de cavalete com canecas e um pão duro."""
    sprite = Sprite(54, 26)
    for x in (-20, 18):
        sprite.paint(capsule(sprite, (x - 3, 0), (x + 3, 14), 1.2) | capsule(sprite, (x + 3, 0), (x - 3, 14), 1.2), "wood", 2)
    sprite.paint(rect(sprite, -25, 25, 14, 17), "wood", 4)
    for x in (-14, 6):
        sprite.paint(rect(sprite, x, x + 4, 17, 22), "wood", 3)
        sprite.paint(rect(sprite, x + 4, x + 6, 18, 21), "wood", 3, bevel=0)
    sprite.paint(ellipse(sprite, 16, 18.5, 4.5, 2.5) & (sprite.Y > 17), "leather", 5)
    sprite.speckle(seed, 0.1)
    return sprite


def anvil(seed: int = 199) -> Sprite:
    sprite = Sprite(34, 28)
    sprite.paint(rect(sprite, -8, 8, 0, 12), "wood", 2 + roundness(sprite, 0, 8, 1.0))  # cepo
    sprite.paint(rect(sprite, -5, 5, 12, 16), "iron", 3)
    sprite.paint(sprite.polygon([(-14, 20), (-9, 16), (9, 16), (11, 20)]), "iron", 4)
    sprite.paint(rect(sprite, -14, 11, 20, 23), "iron", 5)
    sprite.paint(capsule(sprite, (11, 24), (15, 12), 0.8), "wood", 4)  # martelo encostado
    sprite.paint(rect(sprite, 8, 14, 23, 26), "steel", 3)
    return sprite


def war_board(seed: int = 200) -> Sprite:
    """O mural da região: a carta do vale pregada numa tábua, com as marcas
    de onde a praga está e a mesinha das velas ao pé."""
    sprite = Sprite(76, 80)
    for x in (-30, 27):
        sprite.paint(rect(sprite, x, x + 3, 0, 70), "wood", 3)
    board = rect(sprite, -34, 34, 22, 66)
    plank = (sprite.row % 7 == 1).astype(np.int16)
    sprite.paint(board, "wood", 2 - plank + (hash2(sprite.col // 11, sprite.row // 7, seed) > 0.6).astype(np.int16))
    roof = sprite.polygon([(-38, 66), (38, 66), (34, 74), (-34, 74)])
    shingle = ((sprite.col + (sprite.row % 2) * 3) % 6 == 0).astype(np.int16)
    sprite.paint(roof, "wood", 4 - shingle)
    sprite.shade(board & (sprite.Y >= 63), -1)
    # A carta: pergaminho roído, com o vale riscado a carvão.
    edge = hash2(sprite.col // 2, sprite.row // 2, seed + 1) * 2
    chart = (sprite.X > -27 + edge) & (sprite.X < 20 - edge) & (sprite.Y > 28 + edge) & (sprite.Y < 61 - edge)
    sprite.paint(chart, "bone", 3 + (fbm(sprite.col, sprite.row, 8, 0, seed) > 0.5).astype(np.int16), bevel=0)
    road = chart & (np.abs(sprite.Y - (44 + np.sin(sprite.X * 0.25) * 5)) < 0.8)
    sprite.paint(road, "wood", 1, bevel=0)
    for cx, cy in ((-18, 50), (-6, 38), (8, 52)):  # salas
        sprite.paint(rect(sprite, cx - 2, cx + 3, cy - 2, cy + 2) & chart, "wood", 1, bevel=0)
    for cx, cy in ((10, 40), (-12, 44)):  # onde a praga está
        blot = ellipse(sprite, cx, cy, 3.5, 3) & chart & (hash2(sprite.col, sprite.row, seed + 2) < 0.8)
        sprite.paint(blot, "blood", 5, bevel=0)
    sprite.paint(rect(sprite, 13, 14, 36, 46), "steel", 5, bevel=0)  # faca cravada
    sprite.paint(rect(sprite, 12, 15, 46, 48), "leather", 4, bevel=0)
    # Avisos soltos, pregados ao lado.
    for cx, cy, w, h in ((27, 54, 5, 7), (26, 40, 6, 6), (28, 30, 4, 5)):
        sprite.paint(rect(sprite, cx - w / 2, cx + w / 2, cy - h / 2, cy + h / 2), "bone", 4)
        sprite.paint(rect(sprite, cx - 0.5, cx + 0.5, cy + h / 2 - 1.5, cy + h / 2 - 0.5), "iron", 2, bevel=0)
    # Mesinha com velas.
    sprite.paint(rect(sprite, -22, 12, 12, 15), "wood", 4)
    for x in (-19, 8):
        sprite.paint(rect(sprite, x, x + 2, 0, 12), "wood", 2)
    for x, height in ((-14, 5), (-9, 8), (4, 4)):
        sprite.paint(rect(sprite, x, x + 2, 15, 15 + height), "bone", 4, bevel=0)
        sprite.paint(rect(sprite, x, x + 2, 15 + height, 17 + height), "fire", 5, bevel=0)
        sprite.paint(rect(sprite, x, x + 1, 17 + height, 19 + height), "fire", 6, bevel=0)
    sprite.speckle(seed, 0.1)
    return sprite


def beacon(seed: int = 205) -> Sprite:
    """O farol da praga: braseiro grande num soco de pedra. A cor da chama
    (que é do jogo) diz como a região está."""
    sprite = Sprite(44, 74)
    base = rect(sprite, -14, 14, 0, 26)
    masonry(sprite, base, seed, base=3, course=6, brick=12, holes=0.0)
    sprite.shade(base, roundness(sprite, 0, 14, 1.0))
    sprite.paint(rect(sprite, -17, 17, 0, 5), "stone", 3)
    sprite.paint(rect(sprite, -16, 16, 26, 30), "stone", 4)
    sprite.paint(rect(sprite, -2, 2, 30, 50), "iron", 4, bevel=0)
    sprite.paint(rect(sprite, 0, 2, 30, 50), "iron", 2, bevel=0)
    for side in (-1, 1):
        sprite.paint(capsule(sprite, (side * 11.0, 30.0), (side * 3.0, 46.0), 1.0), "iron", 3)
    bowl = sprite.polygon([(-16, 62), (16, 62), (8, 50), (-8, 50)])
    sprite.paint(bowl, "iron", 3 + roundness(sprite, 0, 16, 1.6))
    sprite.paint(rect(sprite, -17, 17, 62, 64), "iron", 5)
    for spike in (-16, -9, 8, 15):
        sprite.paint(rect(sprite, spike, spike + 1, 64, 69), "iron", 4, bevel=0)
    moss(sprite, base, seed, 0.6)
    return sprite


def bell_frame(seed: int = 210) -> Sprite:
    """Cavalete do sino de alarme (o sino é outra peça: ele balança)."""
    sprite = Sprite(60, 96)
    for side in (-1, 1):
        sprite.paint(capsule(sprite, (side * 24.0, 0.5), (side * 12.0, 84.0), 1.8), "wood", 3 if side < 0 else 2)
        sprite.paint(capsule(sprite, (side * 22.0, 20.0), (side * -8.0, 60.0), 0.9), "wood", 2, bevel=0)
    sprite.paint(rect(sprite, -18, 18, 82, 87), "wood", 4)
    roof = sprite.polygon([(-24, 87), (24, 87), (0, 95)])
    sprite.paint(roof, "wood", 3 + (sprite.X < 0).astype(np.int16))
    sprite.paint(rect(sprite, 9, 10, 20, 62), "leather", 4, bevel=0)  # corda de puxar
    sprite.speckle(seed, 0.1)
    return sprite


def bell(seed: int = 211) -> Sprite:
    """Sino de bronze. A âncora é o pé; o jogo o pendura pelo alto."""
    sprite = Sprite(26, 26)
    flare = 5.0 + np.clip((16 - sprite.Y) / 16, 0, 1) ** 2 * 5.5
    body = (np.abs(sprite.X) < flare) & (sprite.Y > 2) & (sprite.Y < 20)
    sprite.paint(body | ellipse(sprite, 0, 19, 5, 3), "gold", 2 + roundness(sprite, 0, 9, 1.8))
    sprite.paint(body & (sprite.row == 5), "gold", 1, bevel=0)
    sprite.paint(rect(sprite, -1, 1, 21, 25), "iron", 3, bevel=0)
    sprite.paint(ellipse(sprite, 0, 1.5, 1.6, 1.6), "iron", 3)  # badalo
    return sprite


def banner(raised: bool, seed: int = 215) -> Sprite:
    """Mastro do estandarte de guerra: recolhido, ou solto ao vento quando a
    região chama todo mundo."""
    sprite = Sprite(56, 128)
    sprite.paint(rect(sprite, -24, -21, 0, 120), "wood", 3)
    sprite.paint(sprite.polygon([(-25, 120), (-20, 120), (-22.5, 127)]), "iron", 5)
    sprite.paint(ellipse(sprite, -22.5, 2, 6, 2.6) & (sprite.Y > 0), "stone", 3)
    if not raised:
        roll = rect(sprite, -21, -16, 70, 112)
        sprite.paint(roll, "crimson", 1 + (sprite.row % 9 == 0).astype(np.int16))
        for y in (78, 94, 106):
            sprite.paint(rect(sprite, -24, -15, y, y + 2), "leather", 4, bevel=0)
        return sprite
    wave = np.sin(sprite.X * 0.22 + 1.0) * 2.5
    hem = 58 + hash2(sprite.col // 3, seed, 5) * 14 + (sprite.X + 21) * 0.2
    cloth = (sprite.X >= -21) & (sprite.X < 23) & (sprite.Y < 114 + wave) & (sprite.Y >= hem + wave)
    fold = (np.sin(sprite.X * 0.5 + sprite.Y * 0.08) > 0.55).astype(np.int16)
    sprite.paint(cloth, "crimson", 4 - fold)
    sprite.shade(cloth & (sprite.Y > 110 + wave), -1)
    # A marca: um crânio pintado a cal.
    head = ellipse(sprite, 1, 94, 7, 7.5) | rect(sprite, -3, 5, 82, 88)
    sprite.paint(head & cloth, "bone", 5, bevel=0)
    sprite.paint((ellipse(sprite, -2, 94, 2, 2.4) | ellipse(sprite, 4, 94, 2, 2.4)) & cloth, "crimson", 1, bevel=0)
    sprite.paint(rect(sprite, 0.5, 1.5, 88, 91) & cloth, "crimson", 1, bevel=0)
    sprite.paint(rect(sprite, -3, 5, 82, 86) & cloth & (sprite.col % 2 == 0), "crimson", 1, bevel=0)
    return sprite
