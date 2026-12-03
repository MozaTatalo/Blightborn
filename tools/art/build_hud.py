"""Monta as peças da HUD do herói a partir da arte gerada no PixelLab.

Entrada (art_src/ui/hud):
  bar_pixellab.png    barra com caveira e espinha enrolada: estrutura vazia
                      (miolo branco) em cima, tubo cheio embaixo. A caveira
                      não é usada; as costelas viram a bola da ponta.
  frame_pixellab.png  moldura do retrato: aro de ferro com uma espinha e poucas costelas brancas se cruzando.

Saída (assets/ui/hud), três camadas do mesmo tamanho por barra:
  <barra>_empty.png   tubo sem líquido
  <barra>_full.png    tubo cheio (o jogo recorta pela fração)
  <barra>_head.png    bola e trança de ossos, por cima de tudo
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
FRAME_BOX = (66, 66, 189, 190)
# O vão do tubo na folha recortada: onde o líquido aparece.
SHEET_TUBE_X = 109
SHEET_TUBE_Y = 18
TUBE_HEIGHT = 21
# A caveira da folha não é usada: a peça começa nas costelas.
RIBS_FROM = 98
RIBS_TO = 200
# As costelas viram uma bola: espremidas na largura e infladas na altura.
BALL_WIDTH = 80
BALL_SWELL = 0.5
# Altura da peça montada e a linha do meio do tubo dentro dela.
HEIGHT = 87
CENTER = 43.5
# Trecho liso do tubo (sem ossos), já na peça montada, de onde se cortam
# colunas para encurtar.
PLAIN_FROM = 230
# Colunas cortadas de cada barra: a mana é mais curta que a vida.
TRIM = {"health": 40, "mana": 120}
# Clareia o osso das barras (vermelho, verde, azul).
BONE_WHITEN = (1.22, 1.24, 1.22)
# Giro de matiz que leva o vermelho do sangue ao azul da mana.
MANA_HUE_SHIFT = 0.62


def _shorten(image: Image.Image, trim: int) -> Image.Image:
    """Tira [trim] colunas do trecho liso do tubo e emenda as pontas."""
    out = Image.new("RGBA", (image.width - trim, image.height))
    out.paste(image.crop((0, 0, PLAIN_FROM, image.height)), (0, 0))
    out.paste(image.crop((PLAIN_FROM + trim, 0, image.width, image.height)), (PLAIN_FROM, 0))
    return out


def _round(t: float) -> float:
    """Perfil de bola: 0 nas pontas, 1 no meio."""
    return max(0.0, 1.0 - (2.0 * t - 1.0) ** 2) ** 0.5


def _ball(image: Image.Image) -> Image.Image:
    """Joga fora a caveira e incha o trecho das costelas até virar bola.

    Coluna a coluna: as costelas são espremidas de RIBS_FROM..RIBS_TO para
    BALL_WIDTH colunas e esticadas na vertical em torno do meio do tubo,
    mais no centro da bola e nada nas pontas. O resto da barra só desloca.
    """
    src = np.array(image)
    middle = SHEET_TUBE_Y + TUBE_HEIGHT / 2.0
    width = BALL_WIDTH + src.shape[1] - RIBS_TO
    out = np.zeros((HEIGHT, width, 4), dtype=np.uint8)
    ys = np.arange(HEIGHT) + 0.5
    for x in range(width):
        if x < BALL_WIDTH:
            t = (x + 0.5) / BALL_WIDTH
            column = RIBS_FROM + int(t * (RIBS_TO - RIBS_FROM))
            scale = 1.0 + BALL_SWELL * _round(t)
        else:
            column = RIBS_TO + x - BALL_WIDTH
            scale = 1.0
        rows = np.floor(middle + (ys - CENTER) / scale).astype(int)
        inside = (rows >= 0) & (rows < src.shape[0])
        out[inside, x] = src[rows[inside], column]
    return Image.fromarray(out)


def _ball_mask(shrink: float = 0.0) -> np.ndarray:
    """Elipse da bola na peça montada."""
    ys, xs = np.mgrid[0:HEIGHT, 0:BALL_WIDTH]
    a = BALL_WIDTH / 2.0 - shrink
    b = HEIGHT / 2.0 - 2.0 - shrink
    return ((xs + 0.5 - BALL_WIDTH / 2.0) / a) ** 2 + ((ys + 0.5 - CENTER) / b) ** 2 <= 1.0


def _hole(shell: np.ndarray) -> np.ndarray:
    """Máscara do vão do tubo: o miolo branco azulado da estrutura."""
    r, b = shell[..., 0].astype(int), shell[..., 2].astype(int)
    # O osso é bege (vermelho acima do azul); o miolo, não.
    hole = (shell[..., :3].min(axis=2) > 185) & (b >= r - 3) & (shell[..., 3] > 0)
    hole[:, :SHEET_TUBE_X] = False
    hole[:SHEET_TUBE_Y] = False
    hole[SHEET_TUBE_Y + TUBE_HEIGHT:] = False
    return hole


def _shell(sheet: Image.Image) -> tuple[Image.Image, Image.Image]:
    """A estrutura de ossos (sem o miolo) e o líquido, já com a bola."""
    shell = np.array(sheet.crop(SHELL_BOX))
    hole = _hole(shell)
    shell[hole, 3] = 0
    bones = np.array(_ball(Image.fromarray(shell)))
    # Osso mais branco, no tom da moldura do retrato (o ferro escuro não muda).
    rgb = bones[..., :3].astype(np.float32)
    bone = (rgb.min(axis=2) > 70) & (rgb[..., 0] >= rgb[..., 2])
    rgb[bone] = np.clip(rgb[bone] * BONE_WHITEN, 0, 255)
    bones[..., :3] = rgb.astype(np.uint8)
    # A metade de fora da bola é aparada em círculo, com contorno escuro.
    half = BALL_WIDTH // 2
    mask = _ball_mask()
    edge = mask & ~_ball_mask(1.5)
    left = bones[:, :half]
    left[~mask[:, :half], 3] = 0
    rim = edge[:, :half] & (left[..., 3] > 0)
    left[rim, :3] = left[rim, :3] // 3

    # Líquido do tubo: atrás dos ossos ele continua (linha inteira do vão),
    # para não sobrar fresta clara entre osso e vidro.
    fill = sheet.crop(FILL_BOX)
    canvas = Image.new("RGBA", (shell.shape[1], shell.shape[0]))
    canvas.paste(fill, (SHEET_TUBE_X, SHEET_TUBE_Y))
    data = np.array(canvas)
    data[~_span(hole), 3] = 0
    liquid = np.array(_ball(Image.fromarray(data)))
    # Líquido da bola: ela inteira cheia, aparecendo entre os ossos.
    inner = _ball_mask(3.0)
    orb = np.array(fill.crop((40, 0, 40 + BALL_WIDTH, fill.height)).resize((BALL_WIDTH, HEIGHT), Image.NEAREST))
    region = liquid[:, :BALL_WIDTH]
    for x in range(BALL_WIDTH):
        # Só entre o primeiro e o último osso da coluna: nada vaza da gaiola.
        solid = np.nonzero(bones[:, x, 3])[0]
        if len(solid) < 2:
            continue
        rows = np.arange(HEIGHT)
        caged = inner[:, x] & (rows > solid.min()) & (rows < solid.max())
        region[caged, x] = orb[caged, x]
    return Image.fromarray(bones), Image.fromarray(liquid)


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
    bones, liquid = _shell(sheet)
    for name, trim in TRIM.items():
        layers = {
            "empty": _shorten(_empty(liquid), trim),
            "full": _shorten(liquid, trim),
            "head": _shorten(bones, trim),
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
