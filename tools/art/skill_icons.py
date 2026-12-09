"""Ícones das habilidades no fundo padrão (pedido do Italo, 2026-12-09).

Todo ícone de habilidade = só o símbolo (PixelLab, 32x32, fundo transparente
ou recortado) por cima do MESMO fundo: quadrado escuro com vinheta suave.
Assim os ícones de todos os heróis ficam iguais de fundo.

Uso: python tools/art/skill_icons.py
Lê tools/art/pixellab_raw/skill_icons/<id>_symbol.png e grava
assets/ui/skills/<id>.png (32x32).
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "tools/art/pixellab_raw/skill_icons"
OUT = ROOT / "assets/ui/skills"
SIZE = 32
CENTER = (46, 38, 40)
EDGE = (12, 9, 10)


def background() -> Image.Image:
    img = Image.new("RGBA", (SIZE, SIZE))
    px = img.load()
    half = (SIZE - 1) / 2.0
    for y in range(SIZE):
        for x in range(SIZE):
            d = (((x - half) ** 2 + (y - half) ** 2) ** 0.5) / (half * 1.42)
            t = min(1.0, d ** 1.6)
            # Degraus de cor (pixel art: sem degradê liso).
            t = round(t * 5) / 5
            px[x, y] = tuple(round(CENTER[i] + (EDGE[i] - CENTER[i]) * t) for i in range(3)) + (255,)
    return img


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for symbol in sorted(RAW.glob("*_symbol.png")):
        skill_id = symbol.name.removesuffix("_symbol.png")
        art = Image.open(symbol).convert("RGBA").resize((SIZE, SIZE), Image.NEAREST)
        icon = background()
        icon.alpha_composite(art)
        icon.save(OUT / f"{skill_id}.png")
        print("gravado", skill_id)


if __name__ == "__main__":
    main()
