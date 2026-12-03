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
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art_src/ui/hud"
OUT = ROOT / "assets/ui/hud"

# Colunas tiradas da arte, da direita para a esquerda (x0, x1 exclusivo):
# um trecho liso dos tubos, para encurtar as barras, e um pedaço da moldura,
# para o vão do retrato ficar menos comprido.
CUTS = [(405, 465), (72, 94)]
# Linhas da arte que separam o tubo de cima (vida) do de baixo (mana).
SPLIT_ROW = 64
# Os tubos só existem à direita desta coluna (já depois dos cortes).
TUBES_FROM = 250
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
