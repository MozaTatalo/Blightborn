"""Tira o retrato de cabeça de um recorte de corpo inteiro já transparente.

Lê assets/portraits/<nome>_corpo.png (recorte feito à mão, com fundo
transparente) e grava assets/portraits/<nome>.png, quadrado de LADO px, com o
rosto no meio: é o que a HUD e a caixa de diálogo mostram dentro do círculo.

Uso: python tools/art/cut_head.py <nome> <x0> <y0> <lado>
  ex.: python tools/art/cut_head.py aurelio 368 62 180
       python tools/art/cut_head.py abigail 340 90 300

Precisa de Pillow.
"""
import sys
from pathlib import Path

from PIL import Image

DIR = Path(__file__).resolve().parents[2] / "assets/portraits"
LADO = 192


def cut(name: str, x0: int, y0: int, side: int) -> None:
    body = Image.open(DIR / f"{name}_corpo.png").convert("RGBA")
    body.crop((x0, y0, x0 + side, y0 + side)).resize((LADO, LADO), Image.LANCZOS).save(DIR / f"{name}.png")


if __name__ == "__main__":
    cut(sys.argv[1], *(int(v) for v in sys.argv[2:5]))
