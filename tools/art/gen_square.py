"""Peças da Praça do Reino (cap. 1), geradas no PixelLab.

Brutos em ``pixellab_raw/square`` (``/v2/map-objects``, view side, 10
gerações ao todo, 2026-12-16):

- ``fountain_edit``: o chafariz seco com o rei sem cabeça. Parte do
  ``fountain_3`` (o único de elevação pura; o 1, o 2 e o 4 mostram a bacia
  vista de cima) com a cabeça apagada e um coto de pedra no pescoço, à mão.
- ``arcade_1``: a arcada de três arcos (a ``arcade_2`` saiu lisa demais).
- ``church_1``: a fachada da igreja de frente (a ``church_2`` ficou menor).

Aqui só se recorta, tira a faixa de terra e os tufos da base e escurece
como as casas ([gen_town.py]). Saída em ``props_pixellab/``; depois
rodar ``gen_props.py``.
"""
import numpy as np
from PIL import Image

import gen_town
from gen_town import build as _build

RAW = gen_town.HERE / "pixellab_raw" / "square"
PIECES = {"fountain_king": "fountain_edit", "arcade": "arcade_1", "church_front": "church_1"}


def _flat_top(name: str) -> None:
    """A arcada vem com as aduelas dos arcos passando da cornija: corta-se
    acima da primeira linha cheia, para o passeio de cima ser reto."""
    path = gen_town.OUT / f"{name}.png"
    image = Image.open(path)
    solid = np.asarray(image)[..., 3] > 127
    rows = solid.sum(axis=1)
    top = int(np.nonzero(rows >= rows.max() * 0.95)[0].min())
    image.crop((0, top, image.width, image.height)).save(path)
    print(name, "topo cortado", top)


def main() -> None:
    gen_town.RAW = RAW
    for name, raw in PIECES.items():
        _build(name, raw)
    _flat_top("arcade")
    _darker("church_front", 0.78)


def _darker(name: str, factor: float) -> None:
    """A igreja vinha de reboco claro e limpo: escurece mais que as casas."""
    path = gen_town.OUT / f"{name}.png"
    pixels = np.asarray(Image.open(path)).astype(np.float32)
    pixels[..., :3] *= factor
    Image.fromarray(pixels.clip(0, 255).astype(np.uint8), "RGBA").save(path)


if __name__ == "__main__":
    main()
