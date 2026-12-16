"""Gera a terra batida das salas de fora da muralha (chão ``soil``).

Pedido do Italo (2026-12-16): os Arredores da Muralha, o Cemitério, a raid
do Coveiro e o resto do lado de fora têm chão de terra, não de pedra. O
chão ``earth`` antigo (lajes com manchas de terra) continua no Refúgio, que
é pátio de castelo.

As cores e o jeito do solo (torrões escuros, raízes finas, pedrinhas
enterradas) saíram de um tileset de plataforma do PixelLab
(``/v2/create-tileset-sidescroller``, modo pro, com uma captura do jogo
como estilo; original em ``tools/art/pixellab_raw/soil/``). O tile dele
tem 32 px e repetido vira grade; por isso a textura é refeita aqui, larga
(256 px, repete sem emenda) e com as miudezas espalhadas à mão.

Saída em assets/stage/:

- ``floor_soil.png`` (256 x 96): a crosta de cima, onde se pisa. Só as
  primeiras linhas são opacas; o resto é transparente e deixa ver o
  recheio;
- ``fill_soil.png`` (256 x 256): o recheio de terra dos maciços que descem
  até o fundo da sala (repete nos dois sentidos, alinhado ao mundo);
- ``lip_soil.png`` (256 x 10): capim seco e torrõezinhos que passam da
  linha do chão para cima (só desenho, sem colisão).
"""
from __future__ import annotations

import numpy as np

from common import ASSETS, fbm, hash2, save_png, value_noise

OUT = ASSETS / "stage"
PERIOD = 256
FILL_HEIGHT = 256
CAP_HEIGHT = 96
LIP = 10
#: Quanto o recheio escurece em relação ao solo da crosta.
FILL_SHADE = 0.8
#: Sombra que a crosta joga no recheio logo abaixo (alfa máximo e altura).
SHADOW_ALPHA, SHADOW_HEIGHT = 0.42, 64

#: Solo, do mais escuro ao mais claro (tirado do tile do PixelLab).
SOIL = np.array([
    (16, 12, 14), (22, 16, 18), (29, 22, 22), (36, 28, 26), (45, 34, 29),
    (55, 41, 33), (66, 50, 39), (80, 61, 45),
], dtype=np.float64)
#: Crosta de cima: terra seca que pega luz.
TOPSOIL = [(58, 45, 34), (72, 57, 41), (88, 70, 50), (104, 84, 59)]
PEBBLE = [(20, 15, 16), (50, 44, 40), (70, 63, 56), (92, 84, 74), (116, 107, 94)]
ROOT = [(30, 22, 19), (58, 43, 31), (84, 65, 46)]
BONE = [(40, 34, 30), (112, 104, 90), (150, 141, 122), (178, 170, 150)]
#: O mato do jogo (o mesmo da lona do Acampamento) e capim seco.
GRASS = [(34, 31, 18), (59, 74, 40), (62, 55, 30), (84, 76, 40), (107, 95, 51), (128, 114, 62)]


def _put(image: np.ndarray, x: int, y: int, color) -> None:
    """Pinta um pixel com a volta no x (e no y, para o recheio)."""
    height, width = image.shape[:2]
    image[y % height, x % width, :3] = color
    if image.shape[2] == 4:
        image[y % height, x % width, 3] = 255


def _soil(width: int, height: int, seed: int) -> np.ndarray:
    """O solo puro: torrões grandes, grão miúdo e veios horizontais leves."""
    y, x = np.mgrid[0:height, 0:width]
    clump = fbm(x, y, 20, PERIOD, seed, octaves=3)
    fine = value_noise(x, y, 5, PERIOD, seed + 7)
    # Veios: a terra assentou em camadas finas, meio tortas.
    layer = value_noise(x, y * 4, 28, PERIOD, seed + 11)
    grain = hash2(x, y, seed + 3)
    tone = 1.2 + clump * 4.2 + (fine - 0.5) * 1.6 + (layer - 0.5) * 1.2
    tone = tone + (grain > 0.9) * 0.9 - (grain < 0.08) * 1.1
    # Gretas entre os torrões: riscos escuros e tortos, e uns buracos de bicho.
    crack = np.abs(fbm(x, y, 26, PERIOD, seed + 23, octaves=3) - 0.5) < 0.014
    crack |= np.abs(fbm(x, y, 15, PERIOD, seed + 29, octaves=2) - 0.5) < 0.008
    tone = np.where(crack, np.minimum(tone, 1.0) - 0.4, tone)
    hole = value_noise(x, y, 4, PERIOD, seed + 19) < 0.06
    tone = np.where(hole, 0.0, tone)
    image = SOIL[np.clip(np.round(tone), 0, len(SOIL) - 1).astype(np.int64)]
    return np.dstack([image, np.full((height, width), 255.0)]).astype(np.uint8)


def _pebble(image: np.ndarray, rng: np.random.Generator, cx: int, cy: int, size: int) -> None:
    """Pedrinha enterrada: oval com luz em cima à esquerda e sombra embaixo."""
    rx = size + 0.5
    ry = max(0.8, size - rng.uniform(0.2, 1.0))
    bumps = rng.uniform(0.75, 1.15, 8)
    for dy in range(-size - 2, size + 3):
        for dx in range(-size - 2, size + 3):
            angle = int(((np.arctan2(dy, dx) + np.pi) / (2 * np.pi)) * 8) % 8
            inside = ((dx / rx) ** 2 + (dy / ry) ** 2) / bumps[angle]
            if inside <= 1.0:
                light = -dx * 0.35 - dy * 0.8
                tone = 2 + (light > 0.6) + (light > 1.6) - (light < -1.2)
                _put(image, cx + dx, cy + dy, PEBBLE[int(np.clip(tone, 1, 4))])
            elif inside <= 1.7 and dy >= 0:
                _put(image, cx + dx, cy + dy, PEBBLE[0])


def _root(image: np.ndarray, rng: np.random.Generator, x: float, y: float, length: int, depth: int = 0) -> None:
    """Raiz fina descendo torta; às vezes abre um galho."""
    heading = rng.uniform(-0.5, 0.5)
    for step in range(length):
        heading = float(np.clip(heading + rng.uniform(-0.35, 0.35), -1.1, 1.1))
        x += heading
        y += 1.0
        tone = 2 if step < length * 0.4 and depth == 0 else 1
        _put(image, int(round(x)), int(y), ROOT[tone])
        _put(image, int(round(x)) + 1, int(y), ROOT[0])
        if depth < 2 and rng.random() < 0.06:
            _root(image, rng, x, y, max(4, (length - step) // 2), depth + 1)


def _bone(image: np.ndarray, rng: np.random.Generator, cx: int, cy: int) -> None:
    """Osso velho enterrado: canela deitada com as duas pontas grossas."""
    length = int(rng.integers(5, 9))
    slope = rng.uniform(-0.3, 0.3)
    for i in range(length):
        x = cx + i
        y = cy + int(round(i * slope))
        _put(image, x, y + 1, BONE[0])
        _put(image, x, y, BONE[2 if i % 3 else 3])
    for end in (0, length - 1):
        x = cx + end
        y = cy + int(round(end * slope))
        _put(image, x, y - 1, BONE[1])
        _put(image, x, y + 1, BONE[1])


def fill_soil(seed: int = 211) -> np.ndarray:
    image = _soil(PERIOD, FILL_HEIGHT, seed)
    rng = np.random.default_rng(seed)
    for _ in range(30):
        size = int(rng.choice([1, 2, 2, 3, 3, 4]))
        _pebble(image, rng, int(rng.integers(0, PERIOD)), int(rng.integers(0, FILL_HEIGHT)), size)
    for _ in range(14):
        _root(image, rng, float(rng.integers(0, PERIOD)), float(rng.integers(0, FILL_HEIGHT)), int(rng.integers(14, 40)))
    for _ in range(5):
        _bone(image, rng, int(rng.integers(0, PERIOD)), int(rng.integers(0, FILL_HEIGHT)))
    # Mais escuro que a crosta: quem manda na tela é a linha do chão.
    image[..., :3] = np.clip(image[..., :3] * FILL_SHADE, 0, 255).astype(np.uint8)
    return image


def floor_soil(seed: int = 223) -> np.ndarray:
    """A crosta: terra seca clara em cima, que se desfaz no solo escuro."""
    image = np.zeros((CAP_HEIGHT, PERIOD, 4), dtype=np.uint8)
    soil = _soil(PERIOD, CAP_HEIGHT, seed)
    x = np.arange(PERIOD)
    # Fundo da crosta torto: 4 a 9 px.
    depth = 6 + np.round(value_noise(x, 0, 14, PERIOD, seed + 5) * 6).astype(np.int64)
    for column in range(PERIOD):
        bottom = int(depth[column])
        for row in range(bottom + 2):
            if row < bottom:
                light = 3 - row // 3 + (hash2(column, row, seed + 9) > 0.82) - (hash2(column, row, seed + 10) < 0.18)
                color = TOPSOIL[int(np.clip(light, 0, 3))] if row < 5 else SOIL[int(np.clip(light + 4, 4, 6))]
                image[row, column, :3] = color
                image[row, column, 3] = 255
            elif hash2(column, row, seed + 12) < 0.5:
                image[row, column] = soil[row, column]
    # Abaixo da crosta: véu escuro que engrossa para baixo, por cima do recheio.
    for row in range(int(depth.min()), SHADOW_HEIGHT):
        alpha = int(255 * SHADOW_ALPHA * min(1.0, (row - 4) / (SHADOW_HEIGHT - 4)))
        empty = image[row, :, 3] == 0
        image[row, empty] = (8, 6, 8, alpha)
    # A beirada de cima: um risco mais claro e uns torrões soltos.
    image[0, :, :3] = np.where((hash2(x, 0, seed + 13) < 0.2)[:, None], TOPSOIL[2], TOPSOIL[3])
    rng = np.random.default_rng(seed)
    for _ in range(14):
        _pebble(image, rng, int(rng.integers(0, PERIOD)), int(rng.integers(2, 7)), 1)
    for _ in range(9):
        _root(image, rng, float(rng.integers(0, PERIOD)), 0.0, int(rng.integers(5, 12)), depth=1)
    return image


def lip_soil(seed: int = 239) -> np.ndarray:
    """Capim seco em touceiras, com vãos de terra pelada entre elas."""
    image = np.zeros((LIP, PERIOD, 4), dtype=np.uint8)
    rng = np.random.default_rng(seed)
    x = 0
    while x < PERIOD:
        x += int(rng.integers(3, 16))
        blades = int(rng.integers(2, 7))
        dead = rng.random() < 0.55
        for blade in range(blades):
            bx = x + blade + int(rng.integers(-1, 2))
            tall = int(rng.integers(2, LIP - 1))
            lean = rng.choice([-1, 0, 0, 1])
            for h in range(tall):
                px = bx + (lean if h >= tall // 2 else 0)
                tip = h >= tall - 1
                if dead:
                    color = GRASS[5] if tip else GRASS[4 if h > tall // 3 else 2]
                else:
                    color = GRASS[3] if tip else GRASS[1 if h > tall // 3 else 0]
                _put(image, px, LIP - 1 - h, color)
        x += blades
    # Torrõezinhos e pedrinhas por cima da linha do chão.
    for _ in range(10):
        px = int(rng.integers(0, PERIOD))
        _put(image, px, LIP - 1, TOPSOIL[1])
        _put(image, px + 1, LIP - 1, PEBBLE[2] if rng.random() < 0.5 else TOPSOIL[2])
    return image


def main() -> None:
    print("Terra de fora da muralha:")
    save_png(floor_soil(), OUT / "floor_soil.png")
    save_png(fill_soil(), OUT / "fill_soil.png")
    save_png(lip_soil(), OUT / "lip_soil.png")


if __name__ == "__main__":
    main()
