"""Tira a auréola clara de papel da borda dos retratos (assets/portraits).

Os retratos são recortados de uma arte em papel claro. O recorte deixa um
fio esbranquiçado de 1 a 3 pixels em volta da figura, que acende sobre os
fundos escuros do jogo. Aqui cada pixel da beirada mais claro que o desenho
logo atrás dele recebe a cor desse desenho; a forma e a transparência não
mudam, então rodar de novo não estraga nada.

Uso: python tools/art/defringe_portraits.py            # todos os retratos
     python tools/art/defringe_portraits.py aurelio    # um só

Precisa de numpy, Pillow e scipy.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
PORTRAITS = ROOT / "assets/portraits"
#: Largura da beirada conferida, em pixels a partir do vazio.
RIM = 3.5
#: Quanto mais claro que o desenho de trás o pixel precisa ser para trocar.
LIGHTER = 10.0


def defringe(rgba: np.ndarray) -> np.ndarray:
    out = rgba.copy()
    rgb = rgba[..., :3].astype(np.float32)
    alpha = rgba[..., 3]
    solid = alpha > 127
    depth = ndimage.distance_transform_edt(solid)
    deep = depth >= RIM
    if not deep.any():
        return out
    _, (near_y, near_x) = ndimage.distance_transform_edt(~deep, return_indices=True)
    behind = rgb[near_y, near_x]
    luma = rgb @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    luma_behind = behind @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    rim = (alpha > 0) & ~deep & (luma > luma_behind + LIGHTER)
    out[..., :3][rim] = behind[rim].astype(np.uint8)
    return out


def main(names: list[str]) -> None:
    paths = [PORTRAITS / f"{name}.png" for name in names] if names else sorted(PORTRAITS.glob("*.png"))
    for path in paths:
        image = np.array(Image.open(path).convert("RGBA"))
        cleaned = defringe(image)
        changed = int((cleaned != image).any(-1).sum())
        Image.fromarray(cleaned).save(path)
        print(f"  {path.relative_to(ROOT)}  {changed} pixels")


if __name__ == "__main__":
    main(sys.argv[1:])
