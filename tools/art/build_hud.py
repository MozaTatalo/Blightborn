"""Monta as peças da HUD do herói a partir da arte gerada no PixelLab.

Entrada (art_src/ui/hud):
  bar_pixellab.png    barra com caveira e espinha enrolada: estrutura vazia
                      (miolo branco) em cima, tubo cheio embaixo.
  frame_pixellab.png  moldura de espinhos para o retrato.

Saída (assets/ui/hud), três camadas do mesmo tamanho por barra:
  <barra>_empty.png   tubo sem líquido
  <barra>_full.png    tubo cheio (o jogo recorta pela fração)
  <barra>_head.png    caveira e ossos, por cima de tudo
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
SHELL_BOX = (17, 9, 624, 67)
FILL_BOX = (106, 87, 576, 108)
FRAME_BOX = (69, 66, 186, 192)
# O vão do tubo dentro da estrutura (já no recorte): onde o líquido aparece.
TUBE_X = 64
TUBE_Y = 18
TUBE_HEIGHT = 21
# A caveira veio grande demais para a barra: é reduzida e encostada na espinha.
SKULL_WIDTH = 98
SKULL_SCALE = 0.62
# Colunas vazias que sobram à esquerda depois de encolher a caveira.
SKULL_SHIFT = 45
# Trecho liso do tubo (sem ossos) de onde se cortam colunas para encurtar.
PLAIN_FROM = 300
# Colunas cortadas de cada barra: a mana é mais curta que a vida.
TRIM = {"health": 110, "mana": 200}
# Giro de matiz que leva o vermelho do sangue ao azul da mana.
MANA_HUE_SHIFT = 0.62


def _shorten(image: Image.Image, trim: int) -> Image.Image:
    """Tira [trim] colunas do trecho liso do tubo e emenda as pontas."""
    out = Image.new("RGBA", (image.width - trim, image.height))
    out.paste(image.crop((0, 0, PLAIN_FROM, image.height)), (0, 0))
    out.paste(image.crop((PLAIN_FROM + trim, 0, image.width, image.height)), (PLAIN_FROM, 0))
    return out


def _shrink_skull(shell: Image.Image) -> Image.Image:
    """Encolhe a caveira, encosta na espinha e corta a sobra da esquerda."""
    skull = shell.crop((0, 0, SKULL_WIDTH, shell.height))
    size = (round(SKULL_WIDTH * SKULL_SCALE), round(shell.height * SKULL_SCALE))
    small = np.array(skull.resize(size, Image.LANCZOS))
    # Borda dura de pixel art: nada de pixel meio transparente.
    small[..., 3] = np.where(small[..., 3] > 128, 255, 0)
    out = shell.copy()
    out.paste(Image.new("RGBA", skull.size), (0, 0))
    out.alpha_composite(Image.fromarray(small), (SKULL_WIDTH + 6 - size[0], (shell.height - size[1]) // 2))
    return out.crop((SKULL_SHIFT, 0, shell.width, shell.height))


def _shell(sheet: Image.Image) -> tuple[Image.Image, np.ndarray]:
    """A caveira com os ossos, e a máscara do vão do tubo (miolo branco)."""
    shell = np.array(_shrink_skull(sheet.crop(SHELL_BOX)))
    r, b = shell[..., 0].astype(int), shell[..., 2].astype(int)
    # O miolo é branco azulado; o osso é bege (vermelho acima do azul).
    hole = (shell[..., :3].min(axis=2) > 185) & (b >= r - 3) & (shell[..., 3] > 0)
    hole[:, :TUBE_X] = False
    hole[:TUBE_Y] = False
    hole[TUBE_Y + TUBE_HEIGHT:] = False
    shell[hole, 3] = 0
    return Image.fromarray(shell), hole


def _liquid(sheet: Image.Image, hole: np.ndarray) -> Image.Image:
    """O líquido só onde há vão: mesma tela da estrutura."""
    fill = sheet.crop(FILL_BOX)
    layer = Image.new("RGBA", (hole.shape[1], hole.shape[0]))
    layer.paste(fill, (TUBE_X, TUBE_Y))
    data = np.array(layer)
    # Atrás dos ossos o líquido continua (linha inteira do vão), para não
    # sobrar fresta clara entre osso e tubo.
    data[~_span(hole), 3] = 0
    return Image.fromarray(data)


def _span(hole: np.ndarray) -> np.ndarray:
    """Preenche cada linha do vão do primeiro ao último pixel."""
    out = np.zeros_like(hole)
    for y in range(hole.shape[0]):
        xs = np.nonzero(hole[y])[0]
        if len(xs):
            out[y, xs.min():xs.max() + 1] = True
    return out


def _empty(tube: Image.Image) -> Image.Image:
    """O mesmo vidro sem o líquido: cinza escuro, com o brilho apagado."""
    data = np.array(tube).astype(np.float32)
    grey = data[..., :3].mean(axis=2, keepdims=True)
    data[..., :3] = np.clip(grey * np.array([0.40, 0.36, 0.40]), 0, 255)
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
    sheet = Image.open(SRC / "bar_pixellab.png").convert("RGBA")
    shell, hole = _shell(sheet)
    liquid = _liquid(sheet, hole)
    for name, trim in TRIM.items():
        layers = {
            "empty": _shorten(_empty(liquid), trim),
            "full": _shorten(liquid, trim),
            "head": _shorten(shell, trim),
        }
        for layer_name, layer in layers.items():
            if name == "mana":
                layer = _shift_red(layer, MANA_HUE_SHIFT)
            layer.save(OUT / f"{name}_{layer_name}.png")
        print(name, layers["head"].size)
    frame = Image.open(SRC / "frame_pixellab.png").convert("RGBA").crop(FRAME_BOX)
    frame.save(OUT / "portrait_frame.png")
    print("portrait_frame", frame.size)


if __name__ == "__main__":
    build()
