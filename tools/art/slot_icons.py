"""Arte do inventário vinda do PixelLab: silhuetas das casas vazias
(assets/ui/slots/<casa>.png) e ícones da ficha (assets/ui/stats/<chave>.png).

Entrada: tools/art/pixellab_raw/slots/<casa>.png, como saiu do PixelLab
(create-image-pixflux, 84x84; arma e colar 128x208). Saída: a mesma arte
em aço cinza apagado, sem cor, no tamanho EXATO em que a casa desenha:
3 px de arte por ponto da tela do jogo (84x84 nas casas de 30, 126x204 na
casa grande), para aparecer 1:1 numa janela 1080p, sem ampliar nem borrar.

Os ícones da ficha seguem a mesma regra (tools/art/pixellab_raw/stats,
48x48 para a marca de 16 pontos), em osso claro em vez de aço apagado.

Uso: python tools/art/slot_icons.py
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "tools/art/pixellab_raw/slots"
OUT = ROOT / "assets/ui/slots"
SMALL = (84, 84)
BIG = (126, 204)
BIG_SLOTS = {"weapon", "amulet"}
# Aço apagado: do contorno quase preto ao brilho do metal (frio, sem cor).
DARK = (16, 15, 19)
LIGHT = (132, 130, 140)
OPACITY = 0.92
STATS_RAW = ROOT / "tools/art/pixellab_raw/stats"
STATS_OUT = ROOT / "assets/ui/stats"
STAT = (48, 48)
# Ficha: preto e branco de verdade, do contorno ao osso claro.
STAT_DARK = (14, 13, 16)
STAT_LIGHT = (236, 232, 224)


def steel(image: Image.Image, dark=DARK, light=LIGHT, opacity=OPACITY, gamma=0.85) -> Image.Image:
    """Tira a cor e prende o desenho na rampa de aço, esticando o contraste."""
    image = image.convert("RGBA")
    pixels = image.load()
    lums = sorted(
        0.299 * pixels[x, y][0] + 0.587 * pixels[x, y][1] + 0.114 * pixels[x, y][2]
        for y in range(image.height) for x in range(image.width) if pixels[x, y][3] > 127
    )
    low, high = lums[int(len(lums) * 0.02)], lums[int(len(lums) * 0.98)]
    span = max(high - low, 1.0)
    for y in range(image.height):
        for x in range(image.width):
            r, g, b, a = pixels[x, y]
            if a <= 127:
                pixels[x, y] = (0, 0, 0, 0)
                continue
            t = min(max((0.299 * r + 0.587 * g + 0.114 * b - low) / span, 0.0), 1.0)
            t = t ** gamma
            pixels[x, y] = tuple(round(dark[i] + (light[i] - dark[i]) * t) for i in range(3)) + (round(255 * opacity),)
    return image


def fit(image: Image.Image, size: tuple[int, int]) -> Image.Image:
    """Apara e centraliza na tela da casa, sem mudar o tamanho do pixel."""
    image = image.crop(image.getbbox())
    if image.width > size[0] or image.height > size[1]:
        left = max((image.width - size[0]) // 2, 0)
        top = max((image.height - size[1]) // 2, 0)
        image = image.crop((left, top, left + min(image.width, size[0]), top + min(image.height, size[1])))
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    canvas.alpha_composite(image, ((size[0] - image.width) // 2, (size[1] - image.height) // 2))
    return canvas


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for source in sorted(RAW.glob("*.png")):
        if source.stem.endswith("_source"):
            continue
        size = BIG if source.stem in BIG_SLOTS else SMALL
        fit(steel(Image.open(source)), size).save(OUT / source.name)
        print(source.stem, size)
    for source in sorted(STATS_RAW.glob("*.png")):
        fit(steel(Image.open(source), STAT_DARK, STAT_LIGHT, 1.0, 0.7), STAT).save(STATS_OUT / source.name)
        print(source.stem, STAT)


if __name__ == "__main__":
    main()
