"""Peças da Praça do Reino (cap. 1), geradas no PixelLab.

Brutos em ``pixellab_raw/square`` (``/v2/map-objects``, view side, 14
gerações ao todo, 2026-12-16):

- ``fountain_edit``: o chafariz seco com o rei sem cabeça. Parte do
  ``fountain_3`` (o único de elevação pura; o 1, o 2 e o 4 mostram a bacia
  vista de cima) com a cabeça apagada e um coto de pedra no pescoço, à mão.
- ``arcade_1``: a arcada de três arcos (a ``arcade_2`` saiu lisa demais).
- ``church_1``: a fachada da igreja de frente (a ``church_2`` ficou menor),
  arruinada à mão em [_ruin_church].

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
    _ruin_church("church_front")


def _darker(name: str, factor: float) -> None:
    """A igreja vinha de reboco claro e limpo: escurece mais que as casas."""
    path = gen_town.OUT / f"{name}.png"
    pixels = np.asarray(Image.open(path)).astype(np.float32)
    pixels[..., :3] *= factor
    Image.fromarray(pixels.clip(0, 255).astype(np.uint8), "RGBA").save(path)



def _ruin_church(name: str) -> None:
    """O PixelLab não sabe estragar a igreja (4 gerações de "em ruína" saíram
    inteiras, guardadas em ``church_ruin_*``): a ruína é feita aqui, à mão,
    nas coordenadas da ``church_1``. Cruz quebrada, pináculo da direita
    partido, rosácea e janelas sem vidro, porta pregada com tábuas e
    fuligem subindo das aberturas."""
    path = gen_town.OUT / f"{name}.png"
    px = np.asarray(Image.open(path)).astype(np.int16).copy()
    h, w = px.shape[:2]
    dark = np.array([14, 12, 18, 255])
    outline = np.array([34, 28, 26, 255])
    lum = px[..., :3].mean(axis=2)
    # A cruz: só um toco do pé dela, com a ponta lascada.
    px[:27, 90:134] = 0
    for x, top in zip(range(107, 117), (29, 27, 28, 30, 27, 28, 29, 31, 28, 30)):
        px[:top, x] = 0
    # O pináculo de dentro da direita partido na metade.
    rng = np.random.default_rng(7)
    for x in range(148, 178):
        px[: 60 + int(rng.integers(0, 5)), x] = 0
    # Rosácea e janelas: o vidro caiu, fica o buraco.
    yy, xx = np.mgrid[0:h, 0:w]
    rose = (xx - 111) ** 2 + (yy - 140) ** 2 <= 19 ** 2
    for box in (rose, (xx >= 27) & (xx <= 48) & (yy >= 180) & (yy <= 243),
                (xx >= 177) & (xx <= 198) & (yy >= 180) & (yy <= 243)):
        hole = box & (lum < 75) & (px[..., 3] > 0)
        px[hole] = dark
    # Um pedaço da rosácea arrancado (embaixo, à direita).
    chunk = rose & ((xx - 111) > 2) & ((yy - 140) > 2)
    px[chunk & (px[..., 3] > 0)] = dark
    # A porta pregada: duas tábuas atravessadas, um pouco tortas.
    for row, slope in ((222, 1), (252, -1)):
        for x in range(84, 142):
            y = row + slope * (x - 84) // 20
            px[y: y + 7, x] = [80, 62, 46, 255]
            px[y, x] = outline
            px[y + 6, x] = outline
            if x in (90, 135):
                px[y + 3, x] = [150, 140, 120, 255]
    # Fuligem: escurece acima de cada abertura, cada vez menos para cima.
    for x0, x1, top in ((84, 142, 205), (24, 52, 175), (174, 202, 175), (88, 134, 118)):
        for i in range(36):
            y = top - i
            if y < 0:
                break
            fade = 0.55 + 0.45 * i / 36
            px[y, x0 + i // 6: x1 - i // 6, :3] = (px[y, x0 + i // 6: x1 - i // 6, :3] * fade).astype(np.int16)
    Image.fromarray(px.clip(0, 255).astype(np.uint8), "RGBA").save(path)
    print(name, "ruína à mão")


if __name__ == "__main__":
    main()
