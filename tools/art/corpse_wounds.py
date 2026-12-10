"""Ferimentos pintados por cima dos corpos do PixelLab.

Os corpos (``props_pixellab/corpse_<quem>_<a|b>.png``) saem da animação de
morte dos sobreviventes vivos. Este script grava variações com sangue na
roupa, poça no chão e flechas cravadas, sem gastar geração: tudo é pintado
pixel a pixel na paleta escura do jogo.

    python tools/art/corpse_wounds.py

Depois rode ``python tools/art/gen_props.py`` para remontar o atlas.
"""

from __future__ import annotations

import random
from pathlib import Path

import numpy as np
from PIL import Image

PIXELLAB = Path(__file__).parent / "props_pixellab"

# Rampa do sangue seco, do escuro para o claro (casada com a carroça).
BLOOD = np.array([[30, 8, 10], [48, 12, 14], [66, 18, 18], [82, 24, 22]], dtype=np.float32)
POOL = [(36, 9, 11), (50, 13, 15), (70, 22, 22)]
SHAFT = (74, 56, 40)
SHAFT_DARK = (34, 24, 18)
FLETCH = (138, 132, 120)
FLETCH_DARK = (84, 78, 70)

## Variações que cada corpo ganha (Italo, 2026-12-06: misturar só sangue,
## 1 flecha, às vezes 2, e sangue + flecha). Nome do arquivo:
## corpse_<quem>_<a|b>_<variação>.png.
WHO = ["peasant", "guard", "woman", "smith", "elder", "washer", "archer"]
VARIANTS = {
    "blood": [("blood", 0)],
    "arrow1": [("arrows", 1)],
    "arrow2": [("arrows", 2)],
    "mixed": [("blood", 0), ("arrows", 1)],
}


def _body(pixels: np.ndarray) -> tuple[int, int, int, int]:
    ys, xs = np.nonzero(pixels[..., 3] > 127)
    return xs.min(), ys.min(), xs.max(), ys.max()


def _stain(pixels: np.ndarray, cx: float, cy: float, rx: float, ry: float, rng: random.Random) -> None:
    """Mancha irregular: tinge só pixels já opacos, preservando a sombra
    (luminância vira degrau da rampa) e o contorno (os mais escuros)."""
    h, w = pixels.shape[:2]
    bumps = [(rng.uniform(-rx, rx) * 0.7, rng.uniform(-ry, ry) * 0.7, rng.uniform(0.5, 1.0)) for _ in range(4)]
    for y in range(h):
        for x in range(w):
            if pixels[y, x, 3] < 128:
                continue
            inside = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < 1.0
            for bx, by, s in bumps:
                inside |= ((x - cx - bx) / (rx * s * 0.6)) ** 2 + ((y - cy - by) / (ry * s * 0.6)) ** 2 < 1.0
            if not inside:
                continue
            lum = pixels[y, x, :3].astype(np.float32).mean()
            if lum < 22:  # contorno
                continue
            edge = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
            if edge > 0.45 and rng.random() < 0.45:
                continue  # borda roída: tecido encharcado, não pintado
            step = int(np.clip(lum / 40.0, 0, 3))
            pixels[y, x, :3] = BLOOD[step]


def _pool(pixels: np.ndarray, x0: int, x1: int, y1: int, rng: random.Random) -> None:
    """Poça rasa nas duas linhas da base, passando um pouco das pontas do
    corpo; só onde está vazio (fica atrás do corpo)."""
    w = pixels.shape[1]
    span = x1 - x0
    left = max(0, x0 + int(span * rng.uniform(0.1, 0.25)) - 12)
    right = min(w - 1, x0 + int(span * rng.uniform(0.65, 0.8)) + 12)
    for row, shrink, col in ((y1, 0, POOL[0]), (y1 - 1, 4, POOL[1]), (y1 - 2, 9, POOL[2])):
        for x in range(left + shrink + rng.randint(0, 3), right - shrink - rng.randint(0, 3)):
            if pixels[row, x, 3] < 128:
                pixels[row, x] = (*col, 255)


def _arrow(pixels: np.ndarray, x: int, y: int, lean: int, length: int) -> None:
    """Flecha cravada: ponta escondida no corpo em (x, y), haste subindo
    inclinada para o lado ``lean`` (-1 ou 1), penas na ponta de cima."""
    pts = []
    for i in range(length):
        px = x + lean * round(i * 0.55)
        py = y - i
        pts.append((px, py))
    for i, (px, py) in enumerate(pts):
        if not (0 <= py < pixels.shape[0] and 0 <= px < pixels.shape[1]):
            continue
        if i < 2 and pixels[py, px, 3] > 127:
            continue  # a ponta fica dentro do corpo
        pixels[py, px] = (*SHAFT, 255)
        side = px - lean
        if 0 <= side < pixels.shape[1] and pixels[py, side, 3] < 128:
            pixels[py, side] = (*SHAFT_DARK, 255)
    # Penas: 3 pixels dos dois lados das últimas linhas da haste.
    for i in range(length - 4, length):
        px, py = pts[i]
        for dx, col in ((-1, FLETCH), (1, FLETCH_DARK)):
            fx = px + dx
            if 0 <= py < pixels.shape[0] and 0 <= fx < pixels.shape[1]:
                pixels[py, fx] = (*col, 255)


def wound(name: str, steps: list[tuple[str, int]]) -> Image.Image:
    pixels = np.asarray(Image.open(PIXELLAB / f"{name}.png").convert("RGBA")).copy()
    for kind, count in steps:
        _apply(pixels, name, kind, count)
    return Image.fromarray(pixels, "RGBA")


def _apply(pixels: np.ndarray, name: str, kind: str, count: int) -> None:
    rng = random.Random(name + kind + str(count))
    x0, y0, x1, y1 = _body(pixels)
    span = x1 - x0
    if kind == "blood":
        cx = x0 + span * rng.uniform(0.4, 0.6)
        _stain(pixels, cx, (y0 + y1) / 2 + 1, span * 0.1, (y1 - y0) * 0.45, rng)
        _pool(pixels, x0, x1, y1, rng)
    else:
        lean = rng.choice((-1, 1))
        for i in range(count):
            ax = int(x0 + span * (0.3 + 0.45 * (i + 0.5) / count) + rng.randint(-2, 2))
            column = np.nonzero(pixels[:, ax, 3] > 127)[0]
            top = int(column.min()) if column.size else y0
            _stain(pixels, ax, top + 2, 2.5, 2.0, rng)
            _arrow(pixels, ax, top + 1, lean, rng.randint(10, 13))


## Guardas mortos sentados (``corpse_guard_sit_<arma>``): o tronco fica em pé
## num lado e as pernas esticadas no outro, então a ferida vai no peito (não
## no meio do corpo) e as flechas entram no tronco e na coxa.
SEATED = {
    "corpse_guard_sit_sword": ("blood", []),
    "corpse_guard_sit_bow": ("arrows", [(0.22, 1), (0.50, -1)]),
    "corpse_guard_sit_spear": ("mixed", [(0.20, 1)]),
}
SEATED_PAD = 12


def seated(name: str, arrows: list[tuple[float, int]], bleed: bool) -> Image.Image:
    """Variação ferida de um guarda sentado. [param arrows]: (posição ao
    longo do corpo de 0 a 1, lado para onde a haste inclina)."""
    source = np.asarray(Image.open(PIXELLAB / f"{name}.png").convert("RGBA"))
    pixels = np.zeros((source.shape[0] + SEATED_PAD, source.shape[1] + SEATED_PAD * 2, 4), dtype=np.uint8)
    pixels[SEATED_PAD:, SEATED_PAD:-SEATED_PAD] = source
    rng = random.Random(name)
    x0, y0, x1, y1 = _body(pixels)
    span, tall = x1 - x0, y1 - y0
    # O tronco é o lado onde o corpo é mais alto (a cabeça).
    head_x = int(np.nonzero(pixels[y0 + 2, :, 3] > 127)[0].mean())
    torso = head_x + (2 if head_x < (x0 + x1) / 2 else -2)
    if bleed:
        _stain(pixels, torso, y0 + tall * 0.62, span * 0.09, tall * 0.2, rng)
        _stain(pixels, torso + 4, y0 + tall * 0.82, span * 0.07, tall * 0.1, rng)
        _pool(pixels, x0, x0 + int(span * 0.7), y1, rng)
    for along, lean in arrows:
        ax = int(x0 + span * along)
        column = np.nonzero(pixels[:, ax, 3] > 127)[0]
        top = int(column.min()) if column.size else y0
        # No tronco a flecha entra no peito, abaixo do elmo.
        hit = top + (int(tall * 0.42) if abs(ax - torso) < span * 0.15 else 1)
        _stain(pixels, ax, hit + 2, 3.0, 2.5, rng)
        _arrow(pixels, ax, hit, lean, rng.randint(11, 13))
    return Image.fromarray(pixels, "RGBA")


def main() -> None:
    for name, (variant, arrows) in SEATED.items():
        seated(name, arrows, variant != "arrows").save(PIXELLAB / f"{name}_{variant}.png")
    for who in WHO:
        for pose in "ab":
            name = f"corpse_{who}_{pose}"
            for variant, steps in VARIANTS.items():
                wound(name, steps).save(PIXELLAB / f"{name}_{variant}.png")
    print(f"{len(WHO) * 2 * len(VARIANTS)} variações gravadas")


if __name__ == "__main__":
    main()
