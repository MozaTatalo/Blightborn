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


# --- Variações da house_a (pente fino 2026-12-16) ----------------------------
# A mesma casa aparecia três vezes na rua. Sem gerar outra no PixelLab, a
# casa ganha duas versões pintadas por cima: tábuas pregadas nas janelas e na
# porta, e uma queimada (fuligem subindo das janelas, rombo no telhado).

WOOD = np.array([71, 52, 43], np.float32)
WOOD_LIGHT = np.array([104, 80, 62], np.float32)
WOOD_DARK = np.array([26, 20, 16], np.float32)
NAIL = np.array([120, 118, 116], np.float32)
VOID = np.array([5, 2, 2], np.float32)
#: Vãos da house_a (x0, y0, x1, y1), medidos no desenho.
WINDOWS_UP = ((50, 102, 89, 141), (143, 102, 181, 141))
WINDOW_LOW = (163, 196, 201, 239)
DOOR = (96, 192, 140, 259)


def _board(rgb: np.ndarray, alpha: np.ndarray, x0: int, x1: int, y: int, tilt: int) -> None:
    """Tábua de 5 px de altura de x0 a x1, subindo ``tilt`` px no caminho."""
    for x in range(x0, x1):
        top = y - round(tilt * (x - x0) / max(1, x1 - x0))
        for row in range(5):
            yy = top + row
            if 0 <= yy < rgb.shape[0] and alpha[yy, x] > 0:
                rgb[yy, x] = WOOD_DARK if row in (0, 4) else (WOOD_LIGHT if row == 1 else WOOD)
        if x in (x0 + 2, x1 - 3):
            if 0 <= top + 2 < rgb.shape[0]:
                rgb[top + 2, x] = NAIL


def boarded(base: Image.Image) -> Image.Image:
    pixels = np.asarray(base).astype(np.float32)
    rgb, alpha = pixels[..., :3], pixels[..., 3]
    for x0, y0, x1, y1 in WINDOWS_UP + (WINDOW_LOW,):
        _board(rgb, alpha, x0 - 3, x1 + 3, y0 + 10, 3)
        _board(rgb, alpha, x0 - 3, x1 + 3, y1 - 14, -2)
    x0, y0, x1, y1 = DOOR
    for y in (y0 + 18, y0 + 38):
        _board(rgb, alpha, x0 - 4, x1 + 4, y, 2 if y < y0 + 30 else -3)
    pixels[..., :3] = np.clip(rgb, 0, 255)
    return Image.fromarray(pixels.astype(np.uint8), "RGBA")


def burnt(base: Image.Image) -> Image.Image:
    pixels = np.asarray(base).astype(np.float32)
    rgb, alpha = pixels[..., :3], pixels[..., 3]
    height, width = alpha.shape
    ys, xs = np.mgrid[0:height, 0:width]
    rng = np.random.default_rng(31)
    # Ruído grosso (blocos de 3 px) para as beiradas não saírem redondas.
    coarse = rng.random((height // 3 + 1, width // 3 + 1)).astype(np.float32)
    noise = np.kron(coarse, np.ones((3, 3), np.float32))[:height, :width]
    soot = np.zeros((height, width), np.float32)
    # Fuligem: o fogo saiu pelas janelas de cima e lambeu o beiral.
    for x0, y0, x1, y1 in WINDOWS_UP:
        cx = (x0 + x1) / 2
        rise = (y0 + 6 - ys).astype(np.float32)
        spread = (x1 - x0) / 2 + 2 + rise.clip(0, None) * 0.25
        inside = (np.abs(xs - cx) < spread + noise * 6) & (rise > -6) & (rise < 62 + noise * 14)
        strength = np.clip(1.0 - rise.clip(0, None) / 70.0, 0.0, 1.0)
        soot = np.maximum(soot, np.where(inside, strength, 0.0))
    soot = np.floor(soot * 3) / 3 * 0.72
    rgb *= (1.0 - soot)[..., None]
    # Vidraça estourada: o miolo da janela vira escuro, a moldura fica.
    for x0, y0, x1, y1 in WINDOWS_UP:
        inner = (xs > x0 + 5) & (xs < x1 - 5) & (ys > y0 + 5) & (ys < y1 - 5) & (alpha > 0)
        rgb[inner & (noise > 0.12)] = VOID
    # Telhas que caíram: um rombo irregular no telhado, do lado da chaminé
    # (a cumeeira em cima fica inteira), com os caibros à mostra.
    cx, cy = 156, 84
    reach = np.sqrt(((xs - cx) / 26.0) ** 2 + ((ys - cy) / 15.0) ** 2) + (noise - 0.5) * 0.5
    hole = (reach < 1.0) & (alpha > 0)
    rim = (reach < 1.18) & ~hole & (alpha > 0)
    rgb[hole] = VOID + 6
    rgb[rim] = rgb[rim] * 0.55
    for rafter in (cx - 14, cx + 2, cx + 16):
        beam = hole & (np.abs(xs - rafter) <= 1)
        rgb[beam] = WOOD_DARK
        rgb[beam & (xs == rafter)] = WOOD
    pixels[..., :3] = np.clip(rgb, 0, 255)
    return Image.fromarray(pixels.astype(np.uint8), "RGBA")


def main() -> None:
    for name, raw in HOUSES.items():
        build(name, raw)
    base = Image.open(OUT / "house_a.png").convert("RGBA")
    boarded(base).save(OUT / "house_a_boarded.png")
    burnt(base).save(OUT / "house_a_burnt.png")
    print("house_a_boarded, house_a_burnt")


if __name__ == "__main__":
    main()
