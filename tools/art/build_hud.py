"""Monta as peças da HUD do herói a partir da arte gerada no PixelLab.

Entrada (art_src/ui/hud):
  bar_pixellab.png    barra com caveira de corvo: estrutura vazia em cima,
                      tubo cheio embaixo (e legendas, que são descartadas).
  frame_pixellab.png  moldura de espinhos para o retrato.

Saída (assets/ui/hud), três camadas do mesmo tamanho por barra:
  <barra>_empty.png   tubo sem líquido
  <barra>_full.png    tubo cheio (o jogo recorta pela fração)
  <barra>_head.png    caveira e espinhos, por cima de tudo
e portrait_frame.png.

A mana é a mesma arte com o vermelho girado para azul. Os números de
recorte daqui batem com as constantes de src/ui/hud/hud_ornate.gd.

Uso: python tools/art/build_hud.py
"""
import colorsys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art_src/ui/hud"
OUT = ROOT / "assets/ui/hud"

# Recortes na folha do PixelLab (x0, y0, x1, y1), fim exclusivo.
HEAD_BOX = (20, 8, 172, 57)
TUBE_BOX = (81, 86, 598, 107)
FRAME_BOX = (69, 66, 186, 192)
# Onde o tubo começa dentro da peça montada e a que altura fica.
TUBE_X = 126
TUBE_Y = 15
# Comprimento do tubo de cada barra, em pixels da arte.
TUBE_LENGTH = {"health": 360, "mana": 270}
# Giro de matiz que leva o vermelho do sangue ao azul da mana.
MANA_HUE_SHIFT = 0.62


def _head(sheet: Image.Image) -> Image.Image:
    head = np.array(sheet.crop(HEAD_BOX))
    # O miolo branco do encaixe some: o tubo aparece por trás dele.
    white = (head[..., :3].min(axis=2) > 200) & (np.arange(head.shape[1])[None, :] > 110)
    head[white, 3] = 0
    return Image.fromarray(head)


def _tube(sheet: Image.Image, length: int) -> Image.Image:
    """Encurta o tubo juntando a ponta esquerda com a ponta direita."""
    tube = sheet.crop(TUBE_BOX)
    left = length // 2
    right = length - left
    out = Image.new("RGBA", (length, tube.height))
    out.paste(tube.crop((0, 0, left, tube.height)), (0, 0))
    out.paste(tube.crop((tube.width - right, 0, tube.width, tube.height)), (left, 0))
    return out


def _empty(tube: Image.Image) -> Image.Image:
    """O mesmo vidro sem o líquido: cinza escuro, com o brilho apagado."""
    data = np.array(tube).astype(np.float32)
    grey = data[..., :3].mean(axis=2, keepdims=True)
    data[..., :3] = np.clip(grey * np.array([0.44, 0.40, 0.44]), 0, 255)
    return Image.fromarray(data.astype(np.uint8))


def _shift_red(image: Image.Image, shift: float) -> Image.Image:
    data = np.array(image)
    for y, x in zip(*np.nonzero(data[..., 3])):
        r, g, b = (int(v) / 255.0 for v in data[y, x, :3])
        h, s, v = colorsys.rgb_to_hsv(r, g, b)
        if s > 0.35 and (h < 0.08 or h > 0.92):
            data[y, x, :3] = [round(c * 255) for c in colorsys.hsv_to_rgb((h + shift) % 1.0, s * 0.85, v)]
    return Image.fromarray(data)


def _layer(size: tuple[int, int], piece: Image.Image, at: tuple[int, int]) -> Image.Image:
    layer = Image.new("RGBA", size)
    layer.paste(piece, at)
    return layer


def build() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.open(SRC / "bar_pixellab.png").convert("RGBA")
    head = _head(sheet)
    for name, length in TUBE_LENGTH.items():
        tube = _tube(sheet, length)
        size = (TUBE_X + length, head.height)
        layers = {
            "empty": _layer(size, _empty(tube), (TUBE_X, TUBE_Y)),
            "full": _layer(size, tube, (TUBE_X, TUBE_Y)),
            "head": _layer(size, head, (0, 0)),
        }
        for layer_name, layer in layers.items():
            if name == "mana":
                layer = _shift_red(layer, MANA_HUE_SHIFT)
            layer.save(OUT / f"{name}_{layer_name}.png")
        print(name, size)
    frame = Image.open(SRC / "frame_pixellab.png").convert("RGBA").crop(FRAME_BOX)
    frame.save(OUT / "portrait_frame.png")
    print("portrait_frame", frame.size)


if __name__ == "__main__":
    build()
