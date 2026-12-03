"""Monta a HUD do herói a partir da arte gerada no PixelLab.

Entrada (art_src/ui/hud):
  hud_pixellab.png   a peça inteira em ferro escuro: medalhão do retrato com
                     espinhos no topo, engastes redondos pequenos (só um fica) e as
                     duas barras finas (vida em cima, mana embaixo), tudo com
                     o miolo vazado.
  fill_pixellab.png  folha antiga de onde sai só o líquido vermelho.

Saída (assets/ui/hud), todas na mesma tela:
  hud_frame.png      o ferro
  health_full.png    líquido da vida        health_empty.png  canal vazio
  mana_full.png      líquido da mana (azul) mana_empty.png    canal vazio
e imprime onde ficam o retrato, os engastes e o trecho útil de cada barra:
copiar para as constantes de src/ui/hud/hud_ornate.gd.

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

# O medalhão veio esticado para os lados (oval): as colunas até aqui são
# apertadas pela metade e ele vira círculo.
MEDALLION_UNTIL = 206
MEDALLION_SQUEEZE = 0.5
# Trecho liso das barras (colunas da folha original) tirado para encurtá-las.
BAR_CUT = (300, 440)
# Líquido vermelho na folha antiga (x0, y0, x1, y1).
FILL_BOX = (120, 87, 590, 108)
# A peça veio com dois engastes pequenos; só o da esquerda fica (nível do
# herói). O de baixo é apagado e o aro do medalhão por baixo dele é refeito
# com um trecho limpo do próprio aro, girado em volta do centro.
DROP_SLOT_MARGIN = 9.0
RIM_PATCH_TURN = -0.8  # radianos: de onde vem o trecho limpo
RIM_PROBE_ANGLE = 0.8  # direção limpa usada para medir o raio de fora do aro

# Giro de matiz que leva o vermelho do sangue ao azul da mana.
MANA_HUE_SHIFT = 0.62


def _resize(image: Image.Image, size: tuple[int, int]) -> Image.Image:
    """Reduz sem franja escura na borda (cor pré-multiplicada pelo alfa)."""
    data = np.array(image).astype(np.float32) / 255.0
    data[..., :3] *= data[..., 3:4]
    small = np.array(Image.fromarray((data * 255).astype(np.uint8)).resize(size, Image.LANCZOS)).astype(np.float32) / 255.0
    alpha = np.maximum(small[..., 3:4], 1e-4)
    small[..., :3] = np.clip(small[..., :3] / alpha, 0, 1)
    return Image.fromarray((small * 255).astype(np.uint8))


def _layout(sheet: Image.Image) -> Image.Image:
    """Medalhão redondo e barras mais curtas."""
    left = sheet.crop((0, 0, MEDALLION_UNTIL, sheet.height))
    left = _resize(left, (round(MEDALLION_UNTIL * MEDALLION_SQUEEZE), sheet.height))
    out = Image.new("RGBA", (left.width + BAR_CUT[0] - MEDALLION_UNTIL + sheet.width - BAR_CUT[1], sheet.height))
    out.paste(left, (0, 0))
    out.paste(sheet.crop((MEDALLION_UNTIL, 0, BAR_CUT[0], sheet.height)), (left.width, 0))
    out.paste(sheet.crop((BAR_CUT[1], 0, sheet.width, sheet.height)), (left.width + BAR_CUT[0] - MEDALLION_UNTIL, 0))
    return out.crop(out.getbbox())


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


def _drop_slot(frame: np.ndarray, portrait: np.ndarray, slot: np.ndarray) -> np.ndarray:
    """Apaga um engaste pequeno e refaz o aro do medalhão por baixo dele."""
    box = _box(portrait)
    cx, cy = (box[0] + box[2]) / 2.0, (box[1] + box[3]) / 2.0
    sbox = _box(slot)
    sx, sy = (sbox[0] + sbox[2]) / 2.0, (sbox[1] + sbox[3]) / 2.0
    reach = max(sbox[2] - sbox[0], sbox[3] - sbox[1]) / 2.0 + DROP_SLOT_MARGIN
    # Raio de fora do aro, medido numa direção sem enfeites.
    outer = (box[2] - box[0]) / 2.0
    while frame[round(cy + np.sin(RIM_PROBE_ANGLE) * (outer + 1)), round(cx + np.cos(RIM_PROBE_ANGLE) * (outer + 1)), 3] > 128:
        outer += 1.0
    out = frame.copy()
    cos, sin = np.cos(RIM_PATCH_TURN), np.sin(RIM_PATCH_TURN)
    height, width = frame.shape[:2]
    for y in range(height):
        for x in range(width):
            if np.hypot(x + 0.5 - sx, y + 0.5 - sy) > reach or portrait[y, x]:
                continue
            dx, dy = x + 0.5 - cx, y + 0.5 - cy
            if np.hypot(dx, dy) > outer + 0.5:
                out[y, x] = 0
                continue
            fx, fy = cx + dx * cos - dy * sin, cy + dx * sin + dy * cos
            out[y, x] = frame[int(fy), int(fx)]
    return out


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


def build() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    frame_image = _layout(Image.open(SRC / "hud_pixellab.png").convert("RGBA"))
    frame = np.array(frame_image)
    holes = _holes(frame)
    # O maior vão é o retrato; os dois compridos, as barras; os dois
    # pequenos, os engastes (esquerda e embaixo).
    portrait = holes[0]
    wide = sorted((h for h in holes[1:] if _box(h)[2] - _box(h)[0] > 3 * (_box(h)[3] - _box(h)[1])), key=lambda h: _box(h)[1])
    small = sorted((h for h in holes[1:] if not any(h is w for w in wide)), key=lambda h: _box(h)[0])
    fill = Image.open(SRC / "fill_pixellab.png").convert("RGBA").crop(FILL_BOX)
    print("size", frame_image.size)
    print("portrait", _box(portrait))
    frame = _drop_slot(frame, portrait, small[1])
    frame_image = Image.fromarray(frame)
    print("slot", _box(small[0]))
    for name, hole in zip(("health", "mana"), wide):
        liquid = _liquid(fill, hole)
        empty = _empty(liquid)
        if name == "mana":
            liquid = _shift_red(liquid, MANA_HUE_SHIFT)
        liquid.save(OUT / f"{name}_full.png")
        empty.save(OUT / f"{name}_empty.png")
        print(name, _box(hole))
    frame_image.save(OUT / "hud_frame.png")


if __name__ == "__main__":
    build()
