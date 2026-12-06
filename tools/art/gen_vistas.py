"""Vistas do capítulo 1: a vila vista do alto, as ameias e os arcos da parede.

O castelo ao longe (``castle_far.png``, visto da muralha) veio do PixelLab
e é aparado aqui (``castle_far()``: sem as nuvens do pé). O da estrada (``castle_small.png``) é o MESMO desenho reduzido aqui
(``castle_small()``), com as cores do original: o castelo cresce conforme se
chega perto sem mudar de cara. Veio
(``create-image-pixflux-background``, 400x224, fundo transparente; o
original está em tools/art/pixellab_raw/vistas/).

Saída em assets/stage/:

- ``village.png``: a vila vista do alto da muralha, tratada a partir de uma
  geração do PixelLab (village_raw.png). Repete na horizontal e desce abaixo
  do horizonte;
- ``merlons.png``: a coroa de ameias que fecha em cima a parede do fundo
  quando ela não vai até o teto (sala "em cima da muralha"). Repete;
- ``window_frame.png``: a moldura de pedra de um arco aberto na parede do
  fundo (ver RoomLayout.add_window): vão de 112 px com arco redondo em cima.

Tudo determinístico. Rodar: ``python tools/art/gen_vistas.py``.
"""
from __future__ import annotations

import numpy as np
from PIL import Image, ImageDraw

from common import ASSETS, RAMPS, hash2, save_png
from gen_stage import backwall

OUT = ASSETS / "stage"
RAW = ASSETS.parent / "tools" / "art" / "pixellab_raw" / "vistas"

#: Brasa: casa ainda queimando.
EMBER = (118, 62, 28, 255)


def village(seed: int = 3) -> np.ndarray:
    """Telhados da vila, a partir da geração do PixelLab (pixellab_raw/vistas/village_raw.png).

    Desbota para o cinza-azulado frio do fundo, apaga quase todas as janelas
    (a vila está abandonada; ficam três brasas) e emenda a imagem com o seu
    espelho, para a faixa repetir sem costura. Embaixo, chão escuro.
    """
    raw = np.array(Image.open(RAW / "village_raw.png").convert("RGBA")).astype(np.float64)
    raw = raw[:137]
    rgb, alpha = raw[..., :3], raw[..., 3]
    lum = (0.3 * rgb[..., 0] + 0.59 * rgb[..., 1] + 0.11 * rgb[..., 2]) / 255.0
    dark, light = np.array([16.0, 20.0, 25.0]), np.array([58.0, 66.0, 72.0])
    out = dark + (light - dark) * np.clip(lum * 1.3, 0, 1)[..., None]
    warm = (rgb[..., 0] > rgb[..., 2] + 25) & (rgb[..., 0] > 120)
    out[warm] = (10, 12, 15)
    rng = np.random.default_rng(seed)
    columns = np.arange(warm.shape[1])[None, :] // 8
    for column in rng.choice(np.unique(np.nonzero(warm)[1] // 8), size=3, replace=False):
        out[warm & (columns == column)] = EMBER[:3]
    half = np.dstack([out, alpha]).clip(0, 255).astype(np.uint8)
    ground = np.zeros((40, half.shape[1], 4), dtype=np.uint8)
    ground[:] = (16, 20, 25, 255)
    half = np.vstack([half, ground])
    return np.hstack([half, half[:, ::-1]])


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


#: Arco aberto na parede do fundo: tamanho, margem do vão e começo do arco.
WINDOW = (104, 184)
WINDOW_MARGIN = 20
WINDOW_TOP = 14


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
    band = (dist >= 0) & (dist < 6)
    rng = np.random.default_rng(seed)
    out = np.zeros((height, width, 4), dtype=np.uint8)
    ramp = RAMPS["stone"]
    # Aduelas: blocos ao longo do arco (pelo ângulo) e fiadas nas ombreiras.
    angle = np.arctan2(py - cy, px - cx)
    block = np.where(in_arch, np.floor((angle + np.pi) / (np.pi / 7)), np.floor(py / 18) + 40)
    tone = 2 + (hash2(block.astype(np.int64), 0, seed) * 2.2).astype(np.int64)
    tone = tone + (dist < 1.5).astype(np.int64)  # aresta de dentro, que pega a luz do céu
    joint = np.where(in_arch, ((angle + np.pi) % (np.pi / 7)) < 0.04, (py % 18) < 1)
    tone[joint] = 0
    colors = np.array(ramp)[np.clip(tone, 0, len(ramp) - 1)]
    out[band, :3] = (colors[band] * 0.62).astype(np.uint8)
    out[band, 3] = 255
    # Peitoril: laje na base do vão, um pouco mais larga que ele.
    sill = (py >= height - 12) & (px >= WINDOW_MARGIN - 6) & (px <= width - WINDOW_MARGIN + 6)
    sill_tone = np.where(py < height - 10, 4, 2)
    out[sill, :3] = (np.array(ramp)[sill_tone[sill]] * 0.62).astype(np.uint8)
    out[sill, 3] = 255
    del rng
    return out


def castle_far() -> np.ndarray:
    """O castelo e o morro, da geração do PixelLab (pixellab_raw/vistas/castle_1.png).

    Sem as nuvens do pé (cortavam sem continuação) e sem o castelo apagado da
    esquerda: corta acima das nuvens e apara o morro em duas encostas.
    """
    raw = np.array(Image.open(RAW / "castle_1.png").convert("RGBA"))
    image = raw[:CASTLE_CUT].copy()
    height, width = image.shape[:2]
    y, x = np.mgrid[0:height, 0:width]
    light = image[..., :3].astype(np.int64).sum(-1) > 80
    image[light & (x < 140) & (image[..., 3] > 0)] = 0
    cx, start, top_half, slope = CASTLE_HILL
    half = top_half + np.clip(y - start, 0, None) * slope
    image[(np.abs(x - cx) > half) & (y >= start)] = 0
    rim = (np.abs(np.abs(x - cx) - half) < 1.0) & (y >= start) & (image[..., 3] > 0)
    image[rim, :3] = (7, 7, 13)
    return image


#: Linha acima das nuvens e o morro aparado: centro, começo, meia largura e inclinação.
CASTLE_CUT = 168
CASTLE_HILL = (225, 110, 96, 1.1)


def castle_small(width: int = 240, height: int = 101) -> np.ndarray:
    """O castelo da muralha reduzido, sem cores novas: cada pixel vira a cor do original mais próxima."""
    source = Image.open(OUT / "castle_far.png").convert("RGBA")
    original = np.array(source)
    colors = np.unique(original[original[..., 3] > 0][:, :3], axis=0).astype(np.float64)
    small = np.array(source.resize((width, height), Image.LANCZOS)).astype(np.float64)
    distance = ((small[..., None, :3] - colors[None, None]) ** 2).sum(-1)
    out = colors[distance.argmin(-1)]
    alpha = np.where(small[..., 3] > 110, 255, 0)
    return np.dstack([out, alpha]).astype(np.uint8)


def castle_near() -> np.ndarray:
    """O castelo visto do pé do portão: o MESMO desenho de castle_far, maior.

    O PixelLab (``image-to-pixelart``, modo fiel) redesenhou o castelo da
    muralha (x 84..380) a 1,73x, sobre o azul do céu
    (pixellab_raw/vistas/castle_near_raw.png). Aqui o céu sai e as cores voltam
    para as do castle_far: muda o tamanho, não a cara.
    """
    raw = np.array(Image.open(RAW / "castle_near_raw.png").convert("RGB")).astype(np.float64)
    sky = np.array([51.0, 55.0, 76.0])
    alpha = np.where(np.abs(raw - sky).max(-1) > 7, 255, 0)
    far = np.array(Image.open(OUT / "castle_far.png").convert("RGBA"))
    colors = np.unique(far[far[..., 3] > 0][:, :3], axis=0).astype(np.float64)
    distance = ((raw[..., None, :] - colors[None, None]) ** 2).sum(-1)
    out = colors[distance.argmin(-1)]
    return np.dstack([out, alpha]).astype(np.uint8)


#: Estandarte dos saqueadores fincado nos telhados da vila (ver StageBackdrop).
BANNER = (9, 18)


def raider_banner() -> np.ndarray:
    """O estandarte do PixelLab (pixellab_raw/vistas/raider_banner_raw.png) no tamanho da vila.

    Reduzido sem cores novas e escurecido para a névoa da distância, mas com o
    vermelho ainda lendo: é o sinal de que os saqueadores tomaram a vila.
    """
    source = Image.open(RAW / "raider_banner_raw.png").convert("RGBA")
    original = np.array(source)
    colors = np.unique(original[original[..., 3] > 0][:, :3], axis=0).astype(np.float64)
    small = np.array(source.resize(BANNER, Image.LANCZOS)).astype(np.float64)
    distance = ((small[..., None, :3] - colors[None, None]) ** 2).sum(-1)
    out = colors[distance.argmin(-1)] * 0.62
    alpha = np.where(small[..., 3] > 90, 255, 0)
    return np.dstack([out, alpha]).astype(np.uint8)


def miasma(width: int = 800, height: int = 112, seed: int = 17) -> np.ndarray:
    """Névoa da praga por cima da vila (ver StageBackdrop): fiapos compridos, em
    pixel (pontilhado de Bayer, 4 níveis), repetindo na horizontal sem costura.
    Branca: o jogo pinta com a cor e o quanto a praga manda.
    """
    rng = np.random.default_rng(seed)
    x = np.arange(width)[None, :] / width * 2 * np.pi
    y = np.arange(height)[:, None] / height
    field = np.zeros((height, width))
    for _ in range(14):
        k = rng.integers(1, 7)
        band = rng.uniform(0.1, 0.9)
        thick = rng.uniform(0.04, 0.12)
        wave = np.sin(k * x + rng.uniform(0, 2 * np.pi)) * 0.5 + 0.5
        drift = np.sin(rng.integers(1, 4) * x + rng.uniform(0, 2 * np.pi)) * 0.06
        field += np.exp(-(((y - band - drift) / thick) ** 2)) * wave ** 2
    # Mais densa embaixo (sobe do chão) e some no alto.
    field *= 0.35 + 0.65 * y
    field = np.clip(field / np.percentile(field, 97), 0, 1)
    bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
    level = np.floor(field * 4 + np.tile(bayer, (height // 4 + 1, width // 4 + 1))[:height, :width]) / 4
    out = np.zeros((height, width, 4), dtype=np.uint8)
    out[..., :3] = 255
    out[..., 3] = (np.clip(level, 0, 1) * 255).astype(np.uint8)
    return out


def castle_big() -> np.ndarray:
    """O castelo grandão, desenho nativo do PixelLab (``create-image-pixen``
    512x512, pixellab_raw/vistas/castle_big_raw.png), com portão e escadaria.

    O céu liso sai por inundação a partir das bordas; a pedra é levada para o
    azul frio e escuro da noite do jogo (as janelas verdes da praga ficam).
    É a ORIGEM de todos os castelos: as outras distâncias são reduções dele.
    """
    image = Image.open(RAW / "castle_big_raw.png").convert("RGB")
    marker = (255, 0, 255)
    width, height = image.size
    for x in range(0, width, 8):
        ImageDraw.floodfill(image, (x, 0), marker, thresh=16)
    for y in range(0, height, 8):
        for x in (0, width - 1):
            if image.getpixel((x, y)) != marker:
                ImageDraw.floodfill(image, (x, y), marker, thresh=16)
    rgb = np.array(image).astype(np.float64)
    sky = (rgb == marker).all(-1)
    lum = (0.3 * rgb[..., 0] + 0.59 * rgb[..., 1] + 0.11 * rgb[..., 2]) / 255.0
    dark, light = np.array([9.0, 10.0, 16.0]), np.array([70.0, 78.0, 92.0])
    out = dark + (light - dark) * np.clip(lum * 1.15, 0, 1)[..., None] ** 1.25
    glow = (rgb[..., 1] > rgb[..., 0] + 30) & (rgb[..., 1] > 110)
    out[glow] = rgb[glow] * np.array([0.5, 0.62, 0.42])
    alpha = np.where(sky, 0, 255)
    full = np.dstack([out, alpha]).clip(0, 255).astype(np.uint8)
    ys, xs = np.nonzero(alpha)
    return full[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def reduce_castle(scale: float) -> np.ndarray:
    """O castelo grandão reduzido, sem cores novas (só reduzir, nunca ampliar)."""
    source = Image.open(OUT / "castle_near.png").convert("RGBA")
    original = np.array(source)
    colors = np.unique(original[original[..., 3] > 0][:, :3], axis=0).astype(np.float64)
    size = (round(source.width * scale), round(source.height * scale))
    small = np.array(source.resize(size, Image.LANCZOS)).astype(np.float64)
    distance = ((small[..., None, :3] - colors[None, None]) ** 2).sum(-1)
    out = colors[distance.argmin(-1)]
    alpha = np.where(small[..., 3] > 110, 255, 0)
    return np.dstack([out, alpha]).astype(np.uint8)


#: Tamanho do castelo em cada distância, em fração do grandão.
CASTLE_FAR = 0.42
CASTLE_SMALL = 0.24


def main() -> None:
    print("Vistas:")
    save_png(castle_big(), OUT / "castle_near.png")
    save_png(reduce_castle(CASTLE_FAR), OUT / "castle_far.png")
    save_png(reduce_castle(CASTLE_SMALL), OUT / "castle_small.png")
    save_png(raider_banner(), OUT / "raider_banner.png")
    save_png(miasma(), OUT / "miasma.png")
    save_png(window_frame(), OUT / "window_frame.png")
    save_png(village(), OUT / "village.png")
    save_png(merlons(), OUT / "merlons.png")


if __name__ == "__main__":
    main()
