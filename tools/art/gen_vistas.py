"""Vistas do capítulo 1: o castelo ao longe, a vila vista do alto e as ameias.

Saída em assets/stage/:

- ``castle.png``: o castelo no morro, cercado pela muralha da vila. Não
  repete: é um marco, que o fundo desenha uma vez só (ver StageBackdrop);
- ``castle_keep.png``: o mesmo castelo sem a muralha da vila, para quem
  está em cima dela;
- ``village.png``: telhados da vila vistos do alto da muralha. Repete na
  horizontal e desce abaixo do horizonte;
- ``merlons.png``: a coroa de ameias que fecha em cima a parede do fundo
  quando ela não vai até o teto (sala "em cima da muralha"). Repete.

Tudo determinístico. Rodar: ``python tools/art/gen_vistas.py``.
"""
from __future__ import annotations

import numpy as np
from PIL import Image, ImageDraw

from common import ASSETS, value_noise, save_png
from gen_stage import BAYER, _wrapped, backwall

OUT = ASSETS / "stage"

#: Tons das silhuetas, do mais longe ao mais perto (o céu do horizonte é ~(43,54,46)).
CASTLE = (19, 24, 29, 255)
CASTLE_FAR = (26, 33, 36, 255)
ROOF_BACK = (21, 26, 30, 255)
ROOF_FRONT = (13, 16, 20, 255)
#: Janela com luz doente da praga e brasa de casa queimada.
BLIGHT_GLOW = (88, 120, 62, 255)
EMBER = (150, 70, 28, 255)


def _haze(image: np.ndarray, start: int, depth: int, color) -> None:
    """Névoa pontilhada do pé para cima: some no tom do horizonte."""
    height, width = image.shape[:2]
    y, x = np.mgrid[0:height, 0:width]
    level = np.clip((y - start) / float(depth), 0, 1)
    veil = (level > BAYER[y % 4, x % 4]) & (image[..., 3] > 0)
    image[veil] = color


def _tower(draw: ImageDraw.ImageDraw, x: int, top: int, base: int, w: int, color, roof: str, rng) -> None:
    draw.rectangle([x, top, x + w, base], fill=color)
    if roof == "spire":
        draw.polygon([(x - 2, top), (x + w // 2, top - int(w * 1.7)), (x + w + 2, top)], fill=color)
        cx, cy = x + w // 2, top - int(w * 1.7)
        draw.line([(cx, cy), (cx, cy - 6)], fill=color)
    elif roof == "broken":
        for step in range(0, w, 3):
            draw.rectangle([x + step, top - int(rng.integers(0, 8)), x + step + 2, top], fill=color)
    else:
        draw.rectangle([x - 2, top - 3, x + w + 2, top], fill=color)
        for step in range(-2, w + 1, 6):
            draw.rectangle([x + step, top - 7, x + step + 3, top - 3], fill=color)


def castle(seed: int = 7, town_wall: bool = True) -> np.ndarray:
    """O castelo no morro, atrás da muralha da vila. 720 x 270, o pé no fim.

    [town_wall] falso: sem a muralha da vila na frente (visto de cima dela).
    """
    width, height = 720, 270
    rng = np.random.default_rng(seed)
    canvas = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    draw = ImageDraw.Draw(canvas)
    # O morro.
    xs = np.arange(width)
    crest = 190 - 46 * np.exp(-((xs - width * 0.5) / 190.0) ** 2) + value_noise(xs, 0, 40, 0, seed) * 8
    for px in range(width):
        draw.line([(px, int(crest[px])), (px, height)], fill=CASTLE_FAR)
    # Torreões do fundo, mais apagados.
    for x, h, w, roof in ((250, 92, 16, "spire"), (440, 84, 14, "spire"), (300, 70, 22, "crown"), (410, 64, 20, "broken")):
        _tower(draw, x, int(crest[x]) - h, int(crest[x]) + 4, w, CASTLE_FAR, roof, rng)
    # Torre de menagem.
    keep_x, keep_w = 330, 64
    keep_base = int(crest[keep_x + keep_w // 2]) + 6
    _tower(draw, keep_x, keep_base - 120, keep_base, keep_w, CASTLE, "crown", rng)
    _tower(draw, keep_x - 8, keep_base - 142, keep_base - 112, 14, CASTLE, "spire", rng)
    _tower(draw, keep_x + keep_w - 6, keep_base - 136, keep_base - 112, 14, CASTLE, "spire", rng)
    _tower(draw, keep_x + 24, keep_base - 150, keep_base - 118, 16, CASTLE, "spire", rng)
    # Muralha do castelo, abraçando o morro, com torres.
    wall_top = keep_base - 36
    draw.rectangle([226, wall_top, 494, keep_base + 20], fill=CASTLE)
    for step in range(226, 494, 7):
        draw.rectangle([step, wall_top - 4, step + 3, wall_top], fill=CASTLE)
    for tx in (218, 290, 404, 486):
        _tower(draw, tx, wall_top - 22, keep_base + 20, 18, CASTLE, "crown" if tx != 290 else "broken", rng)
    # O portão do castelo: o arco escuro no meio da muralha.
    gate_x = 352
    draw.rectangle([gate_x - 4, wall_top - 30, gate_x + 24, keep_base + 20], fill=CASTLE)
    draw.ellipse([gate_x + 3, keep_base - 10, gate_x + 17, keep_base + 4], fill=(8, 9, 12, 255))
    draw.rectangle([gate_x + 3, keep_base - 3, gate_x + 17, keep_base + 20], fill=(8, 9, 12, 255))
    # Janelas: quase todas mortas, umas poucas com a luz verde da praga.
    for wx, wy, glow in ((350, keep_base - 98, True), (372, keep_base - 98, False), (360, keep_base - 72, True),
                         (338, keep_base - 52, False), (382, keep_base - 52, False), (256, int(crest[256]) - 70, True)):
        draw.rectangle([wx, wy, wx + 2, wy + 5], fill=BLIGHT_GLOW if glow else (8, 9, 12, 255))
    # Muralha da vila, mais baixa e na frente, de ponta a ponta.
    if not town_wall:
        image = np.array(canvas)
        _haze(image, height - 50, 50, (36, 46, 43, 255))
        return image
    town_top = height - 44
    draw.rectangle([0, town_top, width, height], fill=CASTLE)
    for step in range(0, width, 8):
        draw.rectangle([step, town_top - 5, step + 4, town_top], fill=CASTLE)
    for tx in range(24, width, 118):
        jitter = int(rng.integers(-10, 10))
        _tower(draw, tx + jitter, town_top - 30, height, 22, CASTLE, "broken" if rng.random() < 0.35 else "crown", rng)
    image = np.array(canvas)
    _haze(image, height - 30, 30, (36, 46, 43, 255))
    return image


def village(seed: int = 19) -> np.ndarray:
    """Telhados da vila vistos do alto da muralha: duas fileiras e uma ou outra brasa."""
    width, height = 512, 190
    rng = np.random.default_rng(seed)

    def row(color, base: int, count: int, scale: float):
        def paint(draw: ImageDraw.ImageDraw, period: int) -> None:
            # Massa contínua de casas por baixo: nada de céu entre elas.
            draw.rectangle([0, base, period * 3, height], fill=color)
            for _ in range(count):
                x = period + int(rng.integers(0, period))
                w = int(rng.integers(20, 46) * scale)
                h = int(rng.integers(14, 30) * scale)
                top = base - h + int(rng.integers(-6, 6))
                draw.rectangle([x, top, x + w, height], fill=color)
                kind = rng.random()
                if kind < 0.6:  # duas águas
                    draw.polygon([(x - 3, top), (x + w // 2, top - int(w * 0.55)), (x + w + 3, top)], fill=color)
                elif kind < 0.82:  # telhado desabado
                    for step in range(0, w, 4):
                        draw.rectangle([x + step, top - int(rng.integers(0, 10)), x + step + 3, top], fill=color)
                else:  # torre de igreja
                    draw.rectangle([x + w // 3, top - 26, x + w // 3 + 8, top], fill=color)
                    draw.polygon([(x + w // 3 - 1, top - 26), (x + w // 3 + 4, top - 42), (x + w // 3 + 9, top - 26)], fill=color)
                if rng.random() < 0.5:  # chaminé
                    cx = x + int(rng.integers(4, max(w - 6, 5)))
                    draw.rectangle([cx, top - 10, cx + 3, top], fill=color)
                if rng.random() < 0.1:  # brasa: casa ainda queimando
                    ex = x + int(rng.integers(3, max(w - 5, 4)))
                    draw.rectangle([ex, top + 6, ex + 2, top + 9], fill=EMBER)
                elif rng.random() < 0.35:  # janela vazia
                    ex = x + int(rng.integers(3, max(w - 5, 4)))
                    draw.rectangle([ex, top + 6, ex + 2, top + 10], fill=(6, 7, 9, 255))
        return _wrapped(width, height, paint)

    back = row(ROOF_BACK, 74, 34, 0.8)
    # Fumaça baixa engolindo o pé da fileira de trás.
    _haze(back, 60, 50, (30, 38, 39, 255))
    front = row(ROOF_FRONT, 128, 26, 1.0)
    mask = front[..., 3] > 0
    back[mask] = front[mask]
    return back


def merlons(seed: int = 73) -> np.ndarray:
    """Ameias em cima da parede do fundo: 64 de largura, 28 de altura, o pé embaixo."""
    wall = backwall(seed)
    width, height = 64, 28
    out = np.zeros((height, width, 4), dtype=np.uint8)
    out[:] = wall[:height, :width]
    y, x = np.mgrid[0:height, 0:width]
    # Dentes de 18 px com vão de 14 px; a cinta de pedra fica nos 10 de baixo.
    gap = (x % 32 >= 18) & (y < height - 10)
    out[gap] = 0
    # Aresta de cima iluminada pelo céu.
    lit = np.zeros_like(gap)
    lit[0] = ~gap[0]
    lit[1:] = (~gap[1:]) & gap[:-1]
    out[lit] = np.clip(out[lit].astype(np.int64) + np.array([22, 24, 28, 0]), 0, 255).astype(np.uint8)
    return out


def main() -> None:
    print("Vistas:")
    save_png(castle(), OUT / "castle.png")
    save_png(castle(town_wall=False), OUT / "castle_keep.png")
    save_png(village(), OUT / "village.png")
    save_png(merlons(), OUT / "merlons.png")


if __name__ == "__main__":
    main()
