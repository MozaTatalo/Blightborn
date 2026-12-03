"""Recorta a figura de corpo inteiro de uma arte e grava para o inventário.

O fundo de papel claro ligado à borda vira transparente, a sobra em volta é
aparada e a figura sai com ALTURA px de altura em assets/portraits/<id>_corpo.png.

Uso: python tools/art/cut_body.py <arte.png> <id>
  ex.: python tools/art/cut_body.py art_src/portraits/aurelio_corpo.png aurelio

Precisa de numpy, Pillow e scipy.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/portraits"
ALTURA = 480
# Acima disto (0..255, no canal mais escuro) o pixel conta como papel.
PAPER = 228


def cut(source: Path, name: str) -> None:
    art = np.array(Image.open(source).convert("RGB")).astype(np.float32)
    labels, _ = ndimage.label(art.min(axis=2) > PAPER)
    edge = (set(labels[0]) | set(labels[-1]) | set(labels[:, 0]) | set(labels[:, -1])) - {0}
    solid = ~np.isin(labels, list(edge))
    # Só o maior pedaço: respingos soltos de tinta ficam de fora.
    pieces, count = ndimage.label(solid)
    if count > 1:
        sizes = ndimage.sum(solid, pieces, range(1, count + 1))
        solid = pieces == (int(np.argmax(sizes)) + 1)
    alpha = np.clip((ndimage.gaussian_filter(solid.astype(np.float32), 0.8) - 0.3) / 0.5, 0, 1)
    rows, cols = np.where(alpha > 0.05)
    box = (cols.min(), rows.min(), cols.max() + 1, rows.max() + 1)
    image = Image.fromarray(np.dstack([art, alpha * 255]).astype(np.uint8)).crop(box)
    width = round(image.width * ALTURA / image.height)
    image.resize((width, ALTURA), Image.LANCZOS).save(OUT / f"{name}_corpo.png")
    print(f"{name}_corpo.png: {width}x{ALTURA}")


if __name__ == "__main__":
    cut(Path(sys.argv[1]), sys.argv[2])
