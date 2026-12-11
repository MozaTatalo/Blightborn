"""Monta as quatro casas de habilidade a partir da arte do PixelLab.

Entrada: art_src/ui/hud/hud_slots_pixellab.png (generate-ui-v2, 640x128): a
peça da HUD refeita com quatro casas de borda fina penduradas por presilhas
embaixo da barra de mana. Daqui só saem as casas e as presilhas (a vida e a
mana do jogo continuam as de build_hud.py).

As casas vieram deitadas (46x25): tiram-se colunas lisas dos dois lados da
presilha até o vão ficar quadrado. Nada é esticado. A haste onde as presilhas
se prendem é apagada: no jogo elas abraçam o fio de experiência.

Saída: assets/ui/hud/skill_frame.png, e imprime o vão de cada casa e a linha
da haste para copiar em src/ui/hud/skill_bar.gd (HOLES, RAIL_Y).

Precisa de numpy, Pillow e scipy.

Uso: python tools/art/build_skill_frame.py
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art_src/ui/hud/hud_slots_pixellab.png"
OUT = ROOT / "assets/ui/hud/skill_frame.png"

ALPHA_MIN = 40
# Linhas da folha: topo das presilhas, e uma linha que só as presilhas cruzam
# (abaixo da haste, acima das casas).
CLASP_TOP = 73
CLASP_PROBE = 82
# Borda da casa em volta do vão, e folga entre duas casas na saída.
BORDER = 5
GAP = 2
# Qual casa da folha serve de modelo (0 = a da esquerda) e quantas saem.
MODEL = 2
IRON_GAIN = 1.5
IRON_LIFT = 8.0
# Quanto o ferro perde do roxo da folha, rumo a um cinza quente.
IRON_GREY = 0.6
IRON_WARM = np.array([1.04, 1.0, 0.97], np.float32)
SLOTS = 4


def _slot_holes(solid: np.ndarray) -> list[tuple[int, int, int, int]]:
    """Vãos das casas (x0, y0, x1, y1), da esquerda para a direita."""
    labels, count = ndimage.label(~solid)
    found = []
    for index in range(1, count + 1):
        ys, xs = np.where(labels == index)
        if ys.min() > CLASP_PROBE and 600 < len(ys) < 3000:
            found.append((xs.min(), ys.min(), xs.max(), ys.max()))
    return sorted(found)


def main() -> None:
    art = np.array(Image.open(SRC).convert("RGBA"))
    art[art[..., 3] <= ALPHA_MIN] = 0
    solid = art[..., 3] > 0
    # Todas as casas saem iguais, da que veio mais limpa (MODEL): a moldura
    # sem o miolo (onde está a presilha) e a presilha recolocada no centro.
    x0, y0, x1, y1 = _slot_holes(solid)[MODEL]
    side = y1 - y0 + 1
    left, right = x0 - BORDER, x1 + BORDER
    columns = np.arange(left, right + 1)
    clasp = columns[solid[CLASP_PROBE, left:right + 1]]
    block = art[CLASP_TOP:y1 + BORDER + 1, left:right + 1]
    patch = block[:y0 - CLASP_TOP, clasp.min() - left:clasp.max() - left + 1].copy()
    cut = (x1 - x0 + 1) - side
    middle = (clasp.min() + clasp.max()) // 2
    keep = (columns < middle - cut // 2) | (columns >= middle - cut // 2 + cut)
    assert clasp.min() >= middle - cut // 2 and clasp.max() < middle - cut // 2 + cut, "presilha fora do corte"
    tile = block[:, keep].copy()
    tile[:y0 - BORDER - CLASP_TOP + 1] = 0
    at = (tile.shape[1] - patch.shape[1]) // 2
    mask = patch[..., 3] > 0
    tile[:patch.shape[0], at:at + patch.shape[1]][mask] = patch[mask]
    tiles = [tile] * SLOTS
    height = max(tile.shape[0] for tile in tiles)
    width = sum(tile.shape[1] for tile in tiles) + GAP * (len(tiles) - 1)
    sheet = np.zeros((height, width, 4), np.uint8)
    at = 0
    for tile in tiles:
        sheet[:tile.shape[0], at:at + tile.shape[1]] = tile
        at += tile.shape[1] + GAP
    # O ferro das casas veio mais escuro que o da peça da vida: clareia.
    lifted = sheet[..., :3].astype(np.float32) * IRON_GAIN + IRON_LIFT
    grey = lifted.mean(axis=2, keepdims=True)
    lifted = lifted + (grey * IRON_WARM - lifted) * IRON_GREY
    sheet[..., :3] = np.clip(lifted, 0, 255).astype(np.uint8)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(sheet).save(OUT)
    print("tamanho", width, height)
    for x0, y0, x1, y1 in _slot_holes_out(sheet[..., 3] > 0):
        print("Rect2(%d, %d, %d, %d)," % (x0, y0, x1 - x0 + 1, y1 - y0 + 1))


def _slot_holes_out(solid: np.ndarray) -> list[tuple[int, int, int, int]]:
    labels, count = ndimage.label(~solid)
    found = []
    for index in range(1, count + 1):
        ys, xs = np.where(labels == index)
        if xs.min() > 0 and ys.min() > 0 and xs.max() < solid.shape[1] - 1 and ys.max() < solid.shape[0] - 1 and len(ys) > 200:
            found.append((xs.min(), ys.min(), xs.max(), ys.max()))
    return sorted(found)


if __name__ == "__main__":
    main()
