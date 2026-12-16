"""``cell_open``: a cela de ``cell_bars`` com o vão vazado (só grades e
moldura de pedra). Quem está preso fica atrás dela, num fundo escuro
desenhado pela sala, e aparece entre as grades. Grava em props_pixellab/."""

from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).parent / "props_pixellab"


def main() -> None:
    image = np.array(Image.open(HERE / "cell_bars.png").convert("RGBA")).astype(int)
    left, top, right, bottom = Image.fromarray(image.astype(np.uint8)).getbbox()
    lum = image[..., :3].mean(-1)
    hole = np.zeros(lum.shape, dtype=bool)
    # Entre as colunas de pedra e abaixo da verga: o que é quase preto vaza.
    hole[top + 6:bottom - 3, left + 10:right - 10] = True
    hole &= lum <= 14
    image[hole] = 0
    Image.fromarray(image.astype(np.uint8)).save(HERE / "cell_open.png")
    print("cell_open.png")


if __name__ == "__main__":
    main()
