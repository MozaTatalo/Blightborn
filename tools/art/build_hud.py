"""Monta a HUD do herói a partir da arte gerada no PixelLab.

Entrada (art_src/ui/hud):
  hud_pixellab.png   a peça inteira em ferro escuro: medalhão redondo do
                     retrato com espinhos, um engaste pequeno (nível), as
                     duas barras com ponta de lança (vida em cima, mana
                     embaixo) e quatro casas de borda fina penduradas por
                     presilhas sob a mana, tudo com o miolo vazado. As casas
                     saem da peça e viram uma casa avulsa; as barras são
                     alongadas.
  fill_pixellab.png  folha antiga de onde sai só o líquido vermelho.

Saída (assets/ui/hud), todas na mesma tela:
  hud_frame.png      o ferro
  health_full.png    líquido da vida        health_empty.png  canal vazio
  mana_full.png      líquido da mana (azul) mana_empty.png    canal vazio
  skill_slot.png     uma casa de habilidade avulsa (só a borda)
e imprime onde ficam o retrato, o engaste e o trecho útil de cada barra:
copiar para BOXES em src/ui/hud/hud_ornate.gd.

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
# O engaste pequeno (nível) veio com o miolo pintado de preto em vez de
# vazado: é a mancha preta redonda deste tamanho (lado, em pixels).
LEVEL_SIDE = (9, 18)
LEVEL_DARK = 26
ALPHA_MIN = 40
# As casas de habilidade vieram penduradas na mana por presilhas. Saem da
# peça: tudo abaixo desta linha, a partir desta coluna (px da peça recortada),
# e as pontas das presilhas que sobem acima da borda da mana.
SLOTS_BELOW = 86
SLOTS_FROM = 118
CLASP_TIP_ROW = 80
CLASP_TIP_UNTIL = 252
# Linhas da borda de cima da barra de mana (ferro acima do vidro).
MANA_TOP_EDGE = (63, 67)
# Casa que vira a casa avulsa (0 = a da esquerda) e a borda em volta do vão.
SLOT_MODEL = 1
SLOT_BORDER = 3
SLOT_CLEAN = 5
# Trecho liso das barras (colunas) repetido para alongá-las.
STRETCH_COLUMNS = (165, 200)
STRETCH_TIMES = 2
# Linha de um vão de barra só conta com esta fração da largura da maior.
BAR_ROW_MIN = 0.6
IRON_DARK = (11, 2, 9, 255)

# Giro de matiz que leva o vermelho do sangue ao azul da mana.
MANA_HUE_SHIFT = 0.62


def _holes(frame: np.ndarray) -> list[np.ndarray]:
    """Vãos fechados da peça, do maior para o menor."""
    empty = frame[..., 3] < 128
    labels, count = ndimage.label(empty)
    outside = set(labels[0]) | set(labels[-1]) | set(labels[:, 0]) | set(labels[:, -1])
    holes = [labels == index for index in range(1, count + 1) if index not in outside]
    holes = [hole for hole in holes if hole.sum() > 150]
    return sorted(holes, key=lambda hole: -int(hole.sum()))


def _box(mask: np.ndarray) -> list[int]:
    ys, xs = np.nonzero(mask)
    return [int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1]


def _level_slot(frame: np.ndarray) -> list[int]:
    """Caixa do miolo preto do engaste pequeno."""
    dark = (frame[..., 3] > 200) & (frame[..., :3].max(axis=2) < LEVEL_DARK)
    labels, count = ndimage.label(dark)
    for index in range(1, count + 1):
        box = _box(labels == index)
        width, height = box[2] - box[0], box[3] - box[1]
        if LEVEL_SIDE[0] <= width <= LEVEL_SIDE[1] and abs(width - height) <= 2 and (labels == index).sum() > 0.6 * width * height:
            return box
    raise SystemExit("engaste do nível não encontrado")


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


def _split_slots(frame: np.ndarray) -> np.ndarray:
    """Tira as casas de habilidade (e as presilhas) de baixo da mana e grava
    uma casa avulsa, sem presilha, em skill_slot.png."""
    holes = [h for h in _holes(frame) if abs((_box(h)[2] - _box(h)[0]) - (_box(h)[3] - _box(h)[1])) <= 3 and _box(h)[1] > SLOTS_BELOW]
    box = _box(sorted(holes, key=lambda h: _box(h)[0])[SLOT_MODEL])
    tile = frame[box[1] - SLOT_BORDER:box[3] + SLOT_BORDER, box[0] - SLOT_BORDER:box[2] + SLOT_BORDER].copy()
    tile[SLOT_BORDER:-SLOT_BORDER, SLOT_BORDER:-SLOT_BORDER] = 0
    # A linha de cima do recorte é só presilha; e onde a presilha cruzava a
    # borda de cima, vale uma coluna limpa da própria borda.
    tile = tile[1:]
    tile[:SLOT_BORDER - 1, SLOT_CLEAN + 1:-SLOT_CLEAN - 1] = tile[:SLOT_BORDER - 1, SLOT_CLEAN:SLOT_CLEAN + 1]
    Image.fromarray(tile).save(OUT / "skill_slot.png")
    print("skill_slot", tile.shape[1], tile.shape[0], "borda", SLOT_BORDER)
    out = frame.copy()
    out[SLOTS_BELOW:, SLOTS_FROM:] = 0
    out[CLASP_TIP_ROW, SLOTS_FROM:CLASP_TIP_UNTIL] = 0
    # A haste das presilhas ficou colada na borda de baixo da mana, com os
    # tocos das presilhas: a borda de baixo passa a ser a de cima espelhada.
    rod = np.nonzero(out[SLOTS_BELOW - 1, :, 3])[0]
    rod = rod[rod >= SLOTS_FROM]
    top = out[MANA_TOP_EDGE[0]:MANA_TOP_EDGE[1], rod]
    bottom = SLOTS_BELOW - 1 - top.shape[0]
    out[bottom:bottom + top.shape[0], rod] = top[::-1]
    out[SLOTS_BELOW - 1, rod] = 0
    return out


def _stretch(frame: np.ndarray) -> np.ndarray:
    """Alonga as duas barras repetindo um trecho liso delas."""
    piece = frame[:, STRETCH_COLUMNS[0]:STRETCH_COLUMNS[1]]
    parts = [frame[:, :STRETCH_COLUMNS[1]]] + [piece] * STRETCH_TIMES + [frame[:, STRETCH_COLUMNS[1]:]]
    return np.concatenate(parts, axis=1)


def _rect(box: list[int]) -> str:
    return "Rect2(%d, %d, %d, %d)" % (box[0], box[1], box[2] - box[0], box[3] - box[1])


def build() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.open(SRC / "hud_pixellab.png").convert("RGBA")
    data = np.array(sheet)
    data[data[..., 3] <= ALPHA_MIN] = 0
    sheet = Image.fromarray(data)
    frame_image = sheet.crop(sheet.getbbox())
    frame = np.array(frame_image)
    frame = _split_slots(frame)
    frame = _stretch(frame)
    frame_image = Image.fromarray(frame)
    holes = _holes(frame)
    # Os dois vãos compridos são as barras (vida em cima); o maior dos
    # outros, o retrato.
    wide = sorted((h for h in holes if _box(h)[2] - _box(h)[0] > 3 * (_box(h)[3] - _box(h)[1])), key=lambda h: _box(h)[1])
    portrait = next(h for h in holes if not any(h is w for w in wide))
    fill = Image.open(SRC / "fill_pixellab.png").convert("RGBA").crop(FILL_BOX)
    print("size", frame_image.size)
    print('"portrait": %s,' % _rect(_box(portrait)))
    print('"slot": %s,' % _rect(_level_slot(frame)))
    for name, hole in zip(("health", "mana"), wide):
        # Um vão de barra pode vir com uma rebarba (frestas da presilha):
        # só valem as linhas largas; a rebarba é tapada de ferro escuro.
        rows = hole.sum(axis=1)
        burr = hole & (rows < BAR_ROW_MIN * rows.max())[:, None]
        hole = hole & ~burr
        frame[burr] = IRON_DARK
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
