"""Monta a moldura das quatro habilidades a partir da arte do PixelLab.

Entrada: art_src/ui/hud/skill_frame_pixellab.png (generate-ui-v2, 512x128):
quatro engastes de ferro escuro numa haste só, com ponta de lança à direita.
Os engastes vieram deitados (60x35): aqui se tiram colunas lisas de cada um
(dos dois lados do espinho do meio) até o vão ficar quadrado, e a haste entre
eles é encurtada. Nada é esticado: o traço fica como saiu.

Saída: assets/ui/hud/skill_frame.png, e imprime o vão de cada casa para
copiar em src/ui/hud/skill_bar.gd (HOLES).

Precisa de numpy, Pillow e scipy.

Uso: python tools/art/build_skill_frame.py
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art_src/ui/hud/skill_frame_pixellab.png"
OUT = ROOT / "assets/ui/hud/skill_frame.png"

# Colunas mantidas em cada vão: as pontas e o miolo (onde fica o espinho).
KEEP_EDGE = 11
KEEP_CORE = 13
# Colunas lisas da haste que sobram entre dois engastes.
RAIL_KEEP = 3
ALPHA_MIN = 40


def _holes(solid: np.ndarray) -> list[tuple[int, int, int, int]]:
    """Os vãos (x0, y0, x1, y1, pontas inclusas), da esquerda para a direita."""
    labels, count = ndimage.label(~solid)
    found = []
    for index in range(1, count + 1):
        ys, xs = np.where(labels == index)
        if 500 < len(ys) < 20000:
            found.append((xs.min(), ys.min(), xs.max(), ys.max()))
    return sorted(found)


def main() -> None:
    art = np.array(Image.open(SRC).convert("RGBA"))
    solid = art[..., 3] > ALPHA_MIN
    holes = _holes(solid)
    keep = np.ones(art.shape[1], bool)
    for x0, _y0, x1, _y1 in holes:
        center = (x0 + x1) // 2
        half = KEEP_CORE // 2
        keep[x0 + KEEP_EDGE:center - half] = False
        keep[center + half + 1:x1 - KEEP_EDGE + 1] = False
    for left, right in zip(holes, holes[1:]):
        columns = np.arange(left[2] + 1, right[0])
        filled = solid[:, columns].sum(0)
        rail = columns[filled < filled.max() * 0.5]
        keep[rail[RAIL_KEEP:]] = False
    art = art[:, keep]
    art[art[..., 3] <= ALPHA_MIN] = 0
    solid = art[..., 3] > 0
    ys, xs = np.where(solid)
    art = art[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    OUT.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(art).save(OUT)
    print("tamanho", art.shape[1], art.shape[0])
    for x0, y0, x1, y1 in _holes(art[..., 3] > 0):
        print("Rect2(%d, %d, %d, %d)," % (x0, y0, x1 - x0 + 1, y1 - y0 + 1))


if __name__ == "__main__":
    main()
