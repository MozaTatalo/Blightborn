"""Fachadas das Casas do Reino (cap. 1), geradas no PixelLab.

Brutos em ``pixellab_raw/town`` (``/v2/map-objects``, view side, 320x320 e
384x320, color_image = a primeira casa; 7 gerações ao todo, 2026-12-16).
Ficaram as três de frente pura (casa_a1, casa_c, casa_e); a casa_a2, a
casa_b1, a casa_b2 e a casa_d mostram a parede do lado (3/4) e não entram.

Aqui só se recorta, tira a faixa de terra e os tufos cor de palha da base
(o piso do jogo já tem o seu) e escurece um pouco: a vila está morta e as
paredes de reboco vinham claras demais. Saída em ``props_pixellab/`` com o
nome da peça; depois rodar ``gen_props.py``.
"""
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).parent
RAW = HERE / "pixellab_raw" / "town"
OUT = HERE / "props_pixellab"

#: peça do jogo -> bruto do PixelLab
HOUSES = {"house_a": "casa_a1", "house_b": "casa_c", "house_c": "casa_e"}
#: Quanto a cor perde de brilho e de saturação (a vila não é de cartão-postal).
DARKEN = 0.82
DESATURATE = 0.3


def _base_strip(pixels: np.ndarray) -> int:
    """Linhas de baixo que são só a faixa de chão/terra que o PixelLab põe
    debaixo da casa: mais largas que a parede logo acima."""
    solid = pixels[..., 3] > 127
    rows = solid.sum(axis=1)
    bottom = np.nonzero(rows)[0].max()
    wall = np.median(rows[bottom - 60: bottom - 20])
    cut = 0
    for row in range(bottom, bottom - 14, -1):
        if rows[row] > wall * 1.04 or rows[row] < wall * 0.6:
            cut = bottom - row + 1
        else:
            break
    return cut


def build(name: str, raw: str) -> None:
    image = Image.open(RAW / f"{raw}.png").convert("RGBA")
    image = image.crop(image.getbbox())
    pixels = np.asarray(image).astype(np.float32)
    cut = _base_strip(pixels.astype(np.uint8))
    if cut:
        pixels = pixels[: pixels.shape[0] - cut]
    rgb = pixels[..., :3]
    grey = rgb.mean(axis=2, keepdims=True)
    rgb = (rgb * (1.0 - DESATURATE) + grey * DESATURATE) * DARKEN
    # Tufos amarelados (capim seco do PixelLab) viram o mato do jogo.
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    straw = (g > b * 1.25) & (r > b * 1.2) & (g >= r * 0.9)
    rgb[straw] = rgb[straw] * np.array([0.62, 0.66, 0.5])
    pixels[..., :3] = np.clip(rgb, 0, 255)
    out = Image.fromarray(pixels.astype(np.uint8), "RGBA")
    out = out.crop(out.getbbox())
    out.save(OUT / f"{name}.png")
    print(name, out.size, "base cortada", cut)


def main() -> None:
    for name, raw in HOUSES.items():
        build(name, raw)


if __name__ == "__main__":
    main()
