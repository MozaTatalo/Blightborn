"""Vistas do capítulo 1: a vila vista do alto, as ameias e os arcos da parede.

O castelo ao longe (``assets/stage/castle_far.png``) veio do PixelLab
(``create-image-pixflux-background``, 400x224, fundo transparente; o
original está em tools/art/pixellab_raw/vistas/).

Saída em assets/stage/:

- ``village.png``: telhados da vila vistos do alto da muralha. Repete na
  horizontal e desce abaixo do horizonte;
- ``merlons.png``: a coroa de ameias que fecha em cima a parede do fundo
  quando ela não vai até o teto (sala "em cima da muralha"). Repete;
- ``window_frame.png``: a moldura de pedra de um arco aberto na parede do
  fundo (ver RoomLayout.add_window): vão de 112 px com arco redondo em cima.

Tudo determinístico. Rodar: ``python tools/art/gen_vistas.py``.
"""
from __future__ import annotations

import numpy as np
from PIL import Image, ImageDraw

from common import ASSETS, RAMPS, hash2, value_noise, save_png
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


#: Arco aberto na parede do fundo: tamanho, margem do vão e raio do arco.
WINDOW = (160, 280)
WINDOW_MARGIN = 24
WINDOW_TOP = 20


def window_frame(seed: int = 91) -> np.ndarray:
    """Moldura de um arco na parede do fundo: aduelas no arco, ombreiras e peitoril."""
    width, height = WINDOW
    radius = (width - WINDOW_MARGIN * 2) / 2.0
    cx, cy = width / 2.0, WINDOW_TOP + radius
    y, x = np.mgrid[0:height, 0:width].astype(np.float64)
    px, py = x + 0.5, y + 0.5
    # Distância de cada pixel para fora do vão (0 dentro).
    in_arch = py < cy
    dist_arch = np.hypot(px - cx, py - cy) - radius
    dist_side = np.maximum(WINDOW_MARGIN - px, px - (width - WINDOW_MARGIN))
    dist = np.where(in_arch, dist_arch, dist_side)
    band = (dist >= 0) & (dist < 8)
    rng = np.random.default_rng(seed)
    out = np.zeros((height, width, 4), dtype=np.uint8)
    ramp = RAMPS["stone"]
    # Aduelas: blocos ao longo do arco (pelo ângulo) e fiadas nas ombreiras.
    angle = np.arctan2(py - cy, px - cx)
    block = np.where(in_arch, np.floor((angle + np.pi) / (np.pi / 9)), np.floor(py / 18) + 40)
    tone = 2 + (hash2(block.astype(np.int64), 0, seed) * 2.2).astype(np.int64)
    tone = tone + (dist < 1.5).astype(np.int64)  # aresta de dentro, que pega a luz do céu
    joint = np.where(in_arch, ((angle + np.pi) % (np.pi / 9)) < 0.03, (py % 18) < 1)
    tone[joint] = 0
    colors = np.array(ramp)[np.clip(tone, 0, len(ramp) - 1)]
    out[band, :3] = (colors[band] * 0.62).astype(np.uint8)
    out[band, 3] = 255
    # Peitoril: laje na base do vão, um pouco mais larga que ele.
    sill = (py >= height - 12) & (px >= WINDOW_MARGIN - 10) & (px <= width - WINDOW_MARGIN + 10)
    sill_tone = np.where(py < height - 10, 4, 2)
    out[sill, :3] = (np.array(ramp)[sill_tone[sill]] * 0.62).astype(np.uint8)
    out[sill, 3] = 255
    del rng
    return out


def main() -> None:
    print("Vistas:")
    save_png(window_frame(), OUT / "window_frame.png")
    save_png(village(), OUT / "village.png")
    save_png(merlons(), OUT / "merlons.png")


if __name__ == "__main__":
    main()
