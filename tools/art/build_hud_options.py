"""Monta as opções novas da peça de vida e mana (provisório, para o Italo
escolher). Cada art_src/ui/hud/hud_option_<nome>_pixellab.png vira
assets/ui/hud/<nome>/ (hud_frame, health/mana _full/_empty) e imprime os vãos
para HudOrnate.VARIANTS. O medalhão vem oval: as colunas antes das barras são
apertadas até o vão do retrato ficar redondo.

Uso: python tools/art/build_hud_options.py
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
import build_hud as base  # noqa: E402


# Trechos lisos das barras tirados de cada opção (colunas, já com o medalhão
# apertado).
CUTS = {"r1": [(200, 280)], "r2": [(150, 290), (385, 425)]}


def _squeeze(image: Image.Image, until: int, factor: float) -> Image.Image:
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


def _holes(frame: np.ndarray) -> list[np.ndarray]:
    """Vãos fechados, do maior para o menor (aceita o engaste pequeno)."""
    from scipy import ndimage
    labels, count = ndimage.label(frame[..., 3] < 128)
    outside = set(labels[0]) | set(labels[-1]) | set(labels[:, 0]) | set(labels[:, -1])
    holes = [labels == index for index in range(1, count + 1) if index not in outside]
    return sorted((h for h in holes if h.sum() > 40), key=lambda h: -int(h.sum()))


def _parts(frame: np.ndarray):
    holes = _holes(frame)
    wide = sorted((h for h in holes if base._box(h)[2] - base._box(h)[0] > 3 * (base._box(h)[3] - base._box(h)[1])), key=lambda h: base._box(h)[1])
    rest = [h for h in holes if not any(h is w for w in wide)]
    return rest[0], rest[1], wide


def build(name: str) -> None:
    out = base.OUT / name
    out.mkdir(parents=True, exist_ok=True)
    sheet = Image.open(base.SRC / f"hud_option_{name}_pixellab.png").convert("RGBA")
    data = np.array(sheet)
    data[data[..., 3] <= base.ALPHA_MIN] = 0
    sheet = Image.fromarray(data)
    sheet = sheet.crop(sheet.getbbox())
    portrait, slot, wide = _parts(np.array(sheet))
    box = base._box(portrait)
    # Aperta até depois do engaste do nível (ele também veio oval); o começo
    # das barras entra junto, mas é só linha reta.
    until = base._box(slot)[2] + 6
    sheet = _squeeze(sheet, until, (box[3] - box[1]) / (box[2] - box[0]))
    frame = np.array(sheet)
    # Barras compridas demais para a tela: saem trechos lisos delas.
    keep = np.ones(frame.shape[1], bool)
    for first, last in CUTS[name]:
        keep[first:last] = False
    frame = frame[:, keep]
    sheet = Image.fromarray(frame)
    portrait, slot, wide = _parts(frame)
    fill = Image.open(base.SRC / "fill_pixellab.png").convert("RGBA").crop(base.FILL_BOX)
    print(name, "size", sheet.size)
    print('"portrait": %s,' % base._rect(base._box(portrait)))
    print('"slot": %s,' % base._rect(base._box(slot)))
    for kind, hole in zip(("health", "mana"), wide):
        liquid = base._liquid(fill, hole)
        empty = base._empty(liquid)
        if kind == "mana":
            liquid = base._shift_red(liquid, base.MANA_HUE_SHIFT)
        liquid.save(out / f"{kind}_full.png")
        empty.save(out / f"{kind}_empty.png")
        print('"%s": %s,' % (kind, base._rect(base._box(hole))))
    Image.fromarray(frame).save(out / "hud_frame.png")


if __name__ == "__main__":
    for option in ("r1", "r2"):
        build(option)
