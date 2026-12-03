"""Monta a HUD do herói a partir da arte gerada no PixelLab.

Entrada (art_src/ui/hud):
  hud_pixellab.png   a peça inteira: moldura de ferro do retrato com uma
                     espinha e costelas brancas que seguem para a direita e
                     viram as duas barras (tubos de vidro de miolo branco).
  fill_pixellab.png  folha antiga de onde sai só o líquido vermelho do tubo.

Saída (assets/ui/hud), todas na mesma tela:
  hud_frame.png      ferro e ossos, com o miolo dos tubos vazado
  health_full.png    líquido da vida        health_empty.png  vidro vazio
  mana_full.png      líquido da mana (azul) mana_empty.png    vidro vazio
  hud.json           onde ficam o vão do retrato e o trecho útil de cada tubo
                     (copiar para BOXES em src/ui/hud/hud_ornate.gd)

Uso: python tools/art/build_hud.py
"""
import colorsys
import json
from pathlib import Path

import numpy as np
from scipy import ndimage
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art_src/ui/hud"
OUT = ROOT / "assets/ui/hud"

# Colunas tiradas da arte, da direita para a esquerda (x0, x1 exclusivo):
# um trecho liso dos tubos, para encurtar as barras, e um pedaço da moldura,
# para o vão do retrato ficar menos comprido.
CUTS = [(405, 465), (72, 94)]
# Vão do retrato na arte já cortada (x0, y0, x1, y1) e a coluna onde a
# moldura acaba.
PORTRAIT_HOLE = (55, 36, 151, 91)
FRAME_UNTIL = 168
# Ossos com o centro à esquerda desta coluna saem da moldura.
BONES_FROM = 150
# Trança de ossos entre a moldura e as barras (colunas) e quanto sobra dela.
BRAID = (172, 258)
BRAID_SQUEEZE = 0.55
# Gaiolas de costelas (colunas), meio de cada tubo (linha) e quanto sobra
# da altura no ponto mais achatado.
CAGES = (258, 350)
TUBE_MIDDLE = (42.5, 81.5)
CAGE_SQUASH = 0.68
# Linhas da arte que separam o tubo de cima (vida) do de baixo (mana).
SPLIT_ROW = 64
# Os tubos só existem à direita desta coluna (já depois dos cortes).
TUBES_FROM = 200
# Líquido vermelho na folha antiga (x0, y0, x1, y1).
FILL_BOX = (120, 87, 590, 108)
# Giro de matiz que leva o vermelho do sangue ao azul da mana.
MANA_HUE_SHIFT = 0.62


def _cut(image: Image.Image) -> Image.Image:
    data = np.array(image)
    for x0, x1 in CUTS:
        data = np.concatenate([data[:, :x0], data[:, x1:]], axis=1)
    return Image.fromarray(data)


def _trim(image: Image.Image) -> Image.Image:
    return image.crop(image.getbbox())


def _outline(data: np.ndarray, cut: np.ndarray) -> None:
    """Fecha com contorno escuro os ossos que ficaram na beira de um corte."""
    solid = data[..., 3] > 0
    near = np.zeros_like(solid)
    near[1:] |= cut[:-1]
    near[:-1] |= cut[1:]
    near[:, 1:] |= cut[:, :-1]
    near[:, :-1] |= cut[:, 1:]
    data[solid & near, :3] = (1, 2, 1)


def _strip_frame_bones(shell: np.ndarray) -> np.ndarray:
    """Tira os ossos de cima da moldura do retrato; ficam só os da direita,
    que são os que seguem para as barras.

    Cada osso é um bloco de pixels claros. Sai inteiro quem tem o centro à
    esquerda de BONES_FROM. Onde o osso cobria o ferro entra ferro copiado
    do vizinho mais próximo; fora do ferro fica vazio.
    """
    data = shell.copy()
    rgb = data[..., :3].astype(int)
    solid = data[..., 3] > 0
    ys, xs = np.mgrid[0:data.shape[0], 0:data.shape[1]]
    bone = solid & (rgb.min(axis=2) > 110) & (rgb[..., 0] >= rgb[..., 2] - 6)
    labels, count = ndimage.label(bone)
    kept = np.zeros_like(bone)
    for index, centre in enumerate(ndimage.center_of_mass(bone, labels, range(1, count + 1)), start=1):
        if centre[1] >= BONES_FROM:
            kept |= labels == index
    # Os ossos que ficam levam junto o contorno e a sombra em volta.
    kept = ndimage.binary_dilation(kept, iterations=2) & solid

    # O aro de ferro: do retângulo do ferro limpo até o vão do retrato.
    clean = solid & (rgb.max(axis=2) > 24) & (rgb.max(axis=2) < 106) & (rgb[..., 2] >= rgb[..., 0] - 3)
    clean &= xs < FRAME_UNTIL
    cols = np.nonzero(clean.sum(axis=0) > 12)[0]
    rows = np.nonzero(clean.sum(axis=1) > 12)[0]
    x0, x1, y0, y1 = cols.min() - 1, cols.max() + 2, rows.min() - 1, rows.max() + 2
    px0, py0, px1, py1 = PORTRAIT_HOLE
    inside = (xs >= x0) & (xs < x1) & (ys >= y0) & (ys < y1)
    ring = inside & ~((xs >= px0) & (xs < px1) & (ys >= py0) & (ys < py1))

    # Fora do aro, tudo que não é osso mantido some.
    data[(xs < FRAME_UNTIL) & ~ring & ~kept] = 0
    # No aro, o que não é ferro limpo vira ferro copiado do vizinho.
    _, (near_y, near_x) = ndimage.distance_transform_edt(~(clean & ring), return_indices=True)
    patch = ring & ~clean & ~kept
    data[patch] = data[near_y[patch], near_x[patch]]
    data[patch, 3] = 255
    # Contorno do aro, por fora e por dentro.
    edge = ring & ~ndimage.binary_erosion(ring)
    data[edge & ~kept] = (1, 2, 1, 255)
    return data


def _shrink_bones(shell: np.ndarray) -> np.ndarray:
    """Deixa os ossos menores sem mexer no ferro nem no tamanho dos tubos.

    1. Tira os ossos de cima da moldura (ver _strip_frame_bones).
    2. Aperta na largura a trança que liga a moldura às barras.
    3. Achata as gaiolas de costelas em volta do começo de cada tubo, mais
       no meio da gaiola e nada nas pontas, para emendar sem degrau.
    """
    data = _strip_frame_bones(shell)
    height, width = data.shape[:2]

    # Trança: menos colunas, escolhidas por igual.
    a, b = BRAID
    keep = a + np.round(np.linspace(0, b - a - 1, round((b - a) * BRAID_SQUEEZE))).astype(int)
    data = np.concatenate([data[:, :a], data[:, keep], data[:, b:]], axis=1)
    shift = (b - a) - len(keep)

    # Gaiolas: cada metade (vida em cima, mana embaixo) achata em torno do
    # meio do seu tubo.
    out = data.copy()
    c0, c1 = CAGES[0] - shift, CAGES[1] - shift
    for top, bottom, middle in ((0, SPLIT_ROW, TUBE_MIDDLE[0]), (SPLIT_ROW, height, TUBE_MIDDLE[1])):
        rows = np.arange(top, bottom)
        for x in range(c0, c1):
            t = (x - c0 + 0.5) / (c1 - c0)
            factor = 1.0 - (1.0 - CAGE_SQUASH) * np.sin(np.pi * t) ** 0.6
            source = np.round(middle + (rows + 0.5 - middle) / factor - 0.5).astype(int)
            ok = (source >= top) & (source < bottom)
            out[rows, x] = 0
            out[rows[ok], x] = data[source[ok], x]
    return out


def _tube_holes(shell: np.ndarray) -> np.ndarray:
    """Máscara do miolo dos tubos: branco azulado (o osso puxa para o bege)."""
    r, b = shell[..., 0].astype(int), shell[..., 2].astype(int)
    hole = (shell[..., :3].min(axis=2) > 185) & (b > r + 3) & (shell[..., 3] > 0)
    hole[:, :TUBES_FROM] = False
    return hole


def _span(hole: np.ndarray) -> np.ndarray:
    """Preenche cada linha do miolo do primeiro ao último pixel: atrás das
    costelas o líquido continua."""
    out = np.zeros_like(hole)
    for y in range(hole.shape[0]):
        xs = np.nonzero(hole[y])[0]
        if len(xs) > 8:
            out[y, xs.min():xs.max() + 1] = True
    return out


def _liquid(fill: Image.Image, mask: np.ndarray) -> tuple[Image.Image, list[int]]:
    """Estica o líquido para caber no miolo de um tubo."""
    ys, xs = np.nonzero(mask)
    box = [int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1]
    piece = fill.resize((box[2] - box[0], box[3] - box[1]), Image.BOX)
    layer = Image.new("RGBA", (mask.shape[1], mask.shape[0]))
    layer.paste(piece, (box[0], box[1]))
    data = np.array(layer)
    data[..., 3] = np.where(mask, 255, 0)
    return Image.fromarray(data), box


def _empty(liquid: Image.Image) -> Image.Image:
    """O mesmo vidro sem o líquido: cinza escuro."""
    data = np.array(liquid).astype(np.float32)
    grey = data[..., :3].mean(axis=2, keepdims=True)
    data[..., :3] = np.clip(grey * np.array([0.34, 0.31, 0.35]), 0, 255)
    return Image.fromarray(data.astype(np.uint8))


def _shift_red(image: Image.Image, shift: float) -> Image.Image:
    data = np.array(image)
    for y, x in zip(*np.nonzero(data[..., 3])):
        r, g, b = (int(v) / 255.0 for v in data[y, x, :3])
        h, s, v = colorsys.rgb_to_hsv(r, g, b)
        if s > 0.35 and (h < 0.08 or h > 0.92):
            data[y, x, :3] = [round(c * 255) for c in colorsys.hsv_to_rgb((h + shift) % 1.0, s * 0.85, v)]
    return Image.fromarray(data)


def _portrait_hole(shell: np.ndarray) -> list[int]:
    """O vão do retrato: a maior área vazia cercada pela moldura."""
    solid = shell[..., 3] > 0
    height, width = solid.shape
    seed = None
    for x in range(40, 200):
        column = np.nonzero(solid[:, x])[0]
        gaps = np.nonzero(np.diff(column) > 30)[0]
        if len(gaps):
            seed = (int(column[gaps[0]]) + 10, x)
            break
    seen = np.zeros_like(solid)
    stack = [seed]
    while stack:
        y, x = stack.pop()
        if y < 0 or x < 0 or y >= height or x >= width or seen[y, x] or solid[y, x]:
            continue
        seen[y, x] = True
        stack += [(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)]
    ys, xs = np.nonzero(seen)
    # Miolo do vão, sem as pontas que escapam por entre as costelas.
    cols = np.nonzero(seen.sum(axis=0) > 0.8 * seen.sum(axis=0).max())[0]
    rows = np.nonzero(seen.sum(axis=1) > 0.8 * seen.sum(axis=1).max())[0]
    return [int(cols.min()), int(rows.min()), int(cols.max()) + 1, int(rows.max()) + 1]


def build() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    shell = np.array(_trim(_cut(Image.open(SRC / "hud_pixellab.png").convert("RGBA"))))
    shell = np.array(_trim(Image.fromarray(_shrink_bones(shell))))
    hole = _tube_holes(shell)
    shell[hole, 3] = 0
    fill = Image.open(SRC / "fill_pixellab.png").convert("RGBA").crop(FILL_BOX)
    meta = {"size": [shell.shape[1], shell.shape[0]], "portrait": _portrait_hole(shell)}
    rows = np.arange(shell.shape[0])[:, None]
    for name, part in (("health", rows < SPLIT_ROW), ("mana", rows >= SPLIT_ROW)):
        liquid, box = _liquid(fill, _span(hole & part))
        empty = _empty(liquid)
        if name == "mana":
            liquid = _shift_red(liquid, MANA_HUE_SHIFT)
        liquid.save(OUT / f"{name}_full.png")
        empty.save(OUT / f"{name}_empty.png")
        meta[name] = box
    Image.fromarray(shell).save(OUT / "hud_frame.png")
    (OUT / "hud.json").write_text(json.dumps(meta, indent="\t") + "\n")
    print(meta)


if __name__ == "__main__":
    build()
