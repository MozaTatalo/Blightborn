"""Monta a HUD do herói a partir da arte gerada no PixelLab.

Entrada (art_src/ui/hud):
  hud_pixellab.png   a peça inteira em ferro escuro (generate-ui-v2 640x128):
                     medalhão rendilhado do retrato com espinhos, um engaste
                     pequeno (nível) e as duas barras compridas com ponta de
                     lança (vida em cima, mana embaixo), tudo com o miolo
                     vazado. O medalhão vem oval: as colunas dele são
                     apertadas até o vão do retrato ficar redondo; e das
                     barras sai um trecho liso, para caberem na tela.
  fill_pixellab.png  folha antiga de onde sai só o líquido vermelho.

Saída (assets/ui/hud), todas na mesma tela:
  hud_frame.png      o ferro
  health_full.png    líquido da vida        health_empty.png  canal vazio
  mana_full.png      líquido da mana (azul) mana_empty.png    canal vazio
e imprime onde ficam o retrato, o engaste e o trecho útil de cada barra:
copiar para BOXES em src/ui/hud/hud_ornate.gd.

As casas de habilidade têm arte própria (assets/ui/hud/skill_slot.png,
recortada da peça anterior; ver build_skill_slots.py).

Precisa de numpy, Pillow e scipy.

Uso: python tools/art/build_hud.py
"""
import colorsys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art_src/ui/hud"
OUT = ROOT / "assets/ui/hud"

# Líquido vermelho na folha antiga (x0, y0, x1, y1).
FILL_BOX = (120, 87, 590, 108)
ALPHA_MIN = 40
# Trecho liso das barras tirado para encurtá-las (colunas, já com o medalhão
# apertado).
BAR_CUT = (200, 280)
# Folga depois do engaste do nível até onde vai o aperto do medalhão.
SQUEEZE_MARGIN = 6
# Menor vão que conta (o engaste do nível é pequeno).
HOLE_MIN = 40

# Giro de matiz que leva o vermelho do sangue ao azul da mana.
MANA_HUE_SHIFT = 0.62


def _holes(frame: np.ndarray) -> list[np.ndarray]:
    """Vãos fechados da peça, do maior para o menor."""
    empty = frame[..., 3] < 128
    labels, count = ndimage.label(empty)
    outside = set(labels[0]) | set(labels[-1]) | set(labels[:, 0]) | set(labels[:, -1])
    holes = [labels == index for index in range(1, count + 1) if index not in outside]
    holes = [hole for hole in holes if hole.sum() > HOLE_MIN]
    return sorted(holes, key=lambda hole: -int(hole.sum()))


def _parts(frame: np.ndarray):
    """Retrato, engaste do nível e as duas barras (vida em cima)."""
    holes = _holes(frame)
    wide = sorted((h for h in holes if _box(h)[2] - _box(h)[0] > 3 * (_box(h)[3] - _box(h)[1])), key=lambda h: _box(h)[1])
    rest = [h for h in holes if not any(h is w for w in wide)]
    return rest[0], rest[1], wide


def _squeeze(image: Image.Image, until: int, factor: float) -> Image.Image:
    """Aperta as colunas até [until] (medalhão oval vira redondo), sem franja."""
    left = image.crop((0, 0, until, image.height))
    data = np.array(left).astype(np.float32) / 255.0
    data[..., :3] *= data[..., 3:4]
    size = (round(until * factor), image.height)
    small = np.array(Image.fromarray((data * 255).astype(np.uint8)).resize(size, Image.LANCZOS)).astype(np.float32) / 255.0
    alpha = np.maximum(small[..., 3:4], 1e-4)
    small[..., :3] = np.clip(small[..., :3] / alpha, 0, 1)
    small[small[..., 3] < 0.35] = 0
    small[..., 3] = np.where(small[..., 3] > 0, 1.0, 0.0)
    left = Image.fromarray((small * 255).astype(np.uint8))
    out = Image.new("RGBA", (left.width + image.width - until, image.height))
    out.paste(left, (0, 0))
    out.paste(image.crop((until, 0, image.width, image.height)), (left.width, 0))
    return out


def _box(mask: np.ndarray) -> list[int]:
    ys, xs = np.nonzero(mask)
    return [int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1]


def _liquid(fill: Image.Image, hole: np.ndarray) -> Image.Image:
    """Estica o líquido no vão de uma barra, um pixel por baixo do ferro."""
    mask = ndimage.binary_dilation(hole)
    box = _box(mask)
    layer = Image.new("RGBA", (hole.shape[1], hole.shape[0]))
    layer.paste(fill.resize((box[2] - box[0], box[3] - box[1]), Image.BOX), (box[0], box[1]))
    data = np.array(layer)
    data[..., 3] = np.where(mask, 255, 0)
    return Image.fromarray(data)


def _empty(liquid: Image.Image) -> Image.Image:
    data = np.array(liquid).astype(np.float32)
    grey = data[..., :3].mean(axis=2, keepdims=True)
    data[..., :3] = np.clip(grey * np.array([0.20, 0.18, 0.20]), 0, 255)
    return Image.fromarray(data.astype(np.uint8))


def _shift_red(image: Image.Image, shift: float) -> Image.Image:
    data = np.array(image)
    for y, x in zip(*np.nonzero(data[..., 3])):
        r, g, b = (int(v) / 255.0 for v in data[y, x, :3])
        h, s, v = colorsys.rgb_to_hsv(r, g, b)
        if s > 0.35 and (h < 0.08 or h > 0.92):
            data[y, x, :3] = [round(c * 255) for c in colorsys.hsv_to_rgb((h + shift) % 1.0, s * 0.85, v)]
    return Image.fromarray(data)


def _rect(box: list[int]) -> str:
    return "Rect2(%d, %d, %d, %d)" % (box[0], box[1], box[2] - box[0], box[3] - box[1])


def build() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.open(SRC / "hud_pixellab.png").convert("RGBA")
    data = np.array(sheet)
    data[data[..., 3] <= ALPHA_MIN] = 0
    sheet = Image.fromarray(data)
    sheet = sheet.crop(sheet.getbbox())
    portrait, slot, _wide = _parts(np.array(sheet))
    box = _box(portrait)
    # Aperta até depois do engaste do nível (ele também veio oval); o começo
    # das barras entra junto, mas é só linha reta.
    sheet = _squeeze(sheet, _box(slot)[2] + SQUEEZE_MARGIN, (box[3] - box[1]) / (box[2] - box[0]))
    frame = np.array(sheet)
    keep = np.ones(frame.shape[1], bool)
    keep[BAR_CUT[0]:BAR_CUT[1]] = False
    frame = frame[:, keep]
    portrait, slot, wide = _parts(frame)
    fill = Image.open(SRC / "fill_pixellab.png").convert("RGBA").crop(FILL_BOX)
    print("size", frame.shape[1], frame.shape[0])
    print('"portrait": %s,' % _rect(_box(portrait)))
    print('"slot": %s,' % _rect(_box(slot)))
    for name, hole in zip(("health", "mana"), wide):
        liquid = _liquid(fill, hole)
        empty = _empty(liquid)
        if name == "mana":
            liquid = _shift_red(liquid, MANA_HUE_SHIFT)
        liquid.save(OUT / f"{name}_full.png")
        empty.save(OUT / f"{name}_empty.png")
        print('"%s": %s,' % (name, _rect(_box(hole))))
    Image.fromarray(frame).save(OUT / "hud_frame.png")


if __name__ == "__main__":
    build()
