"""Kit de desenho em perfil (visão lateral) para o cenário.

Cada peça é pintada num :class:`Sprite`: uma tela de pixels com o eixo X para
a direita, o Y para cima e a origem no chão, ao centro da base. Nada aqui tem
profundidade ou topo oblíquo: a peça é vista de frente, chapada, como num
jogo de plataforma. O volume vem só do sombreado.

Convenções de luz (iguais em todas as peças): a lua vem de cima e da
esquerda. Borda de cima/esquerda de cada forma clareia um tom; a de
baixo/direita escurece um tom.
"""
from __future__ import annotations

import numpy as np
from PIL import Image, ImageDraw

from common import OUTLINE, RAMPS, crop_to_content, hash2

RAMP_NAMES = list(RAMPS)
#: Cor que multiplica as peças do plano do fundo (muro): mais escuras e frias,
#: para os atores e os props se destacarem na frente.
FAR_TINT = (0.60, 0.62, 0.72)


class Sprite:
    """Tela de uma peça. Guarda material e tom por pixel; a cor sai no fim."""

    def __init__(self, width: int, height: int) -> None:
        self.width, self.height = width, height
        cols, rows = np.meshgrid(np.arange(width), np.arange(height))
        #: Coluna/linha inteiras a partir do canto de baixo à esquerda.
        self.col, self.row = cols, height - 1 - rows
        #: Centro de cada pixel, com a origem no chão, ao centro.
        self.X, self.Y = cols - width / 2 + 0.5, height - rows - 0.5
        self.material = np.full((height, width), -1, dtype=np.int16)
        self.tone = np.zeros((height, width), dtype=np.int16)
        self.far = np.zeros((height, width), dtype=bool)

    # --- Pintura ---------------------------------------------------------------

    def paint(self, mask: np.ndarray, ramp: str, tone=3, bevel: int = 1) -> np.ndarray:
        """Pinta ``mask`` com a rampa. ``tone`` pode ser um array. Devolve a máscara."""
        mask = np.asarray(mask, dtype=bool)
        self.material[mask] = RAMP_NAMES.index(ramp)
        self.tone[mask] = (np.zeros(mask.shape, dtype=np.int16) + np.asarray(tone, dtype=np.int16))[mask]
        if bevel:
            lit, shaded = edges(mask)
            self.tone[lit] += bevel
            self.tone[shaded] -= bevel
        return mask

    def shade(self, mask: np.ndarray, delta) -> None:
        """Soma ``delta`` ao tom dos pixels já pintados dentro de ``mask``."""
        mask = np.asarray(mask, dtype=bool) & self.filled
        self.tone[mask] += (np.zeros(mask.shape, dtype=np.int16) + np.asarray(delta, dtype=np.int16))[mask]

    def cut(self, mask: np.ndarray) -> None:
        self.material[np.asarray(mask, dtype=bool)] = -1

    def push_back(self, mask: np.ndarray | None = None) -> None:
        """Marca pixels como plano do fundo (ver :data:`FAR_TINT`)."""
        self.far |= self.filled if mask is None else (np.asarray(mask, dtype=bool) & self.filled)

    @property
    def filled(self) -> np.ndarray:
        return self.material >= 0

    def speckle(self, seed: int, amount: float = 0.1, mask: np.ndarray | None = None) -> None:
        """Granulado: alguns pixels um tom acima ou abaixo."""
        noise = hash2(self.col, self.row, seed)
        area = self.filled if mask is None else (mask & self.filled)
        self.tone[area & (noise < amount / 2)] -= 1
        self.tone[area & (noise > 1 - amount / 2)] += 1

    def polygon(self, points: list[tuple[float, float]]) -> np.ndarray:
        """Máscara de um polígono dado em coordenadas da peça."""
        image = Image.new("L", (self.width, self.height), 0)
        mapped = [(x + self.width / 2 - 0.5, self.height - y - 0.5) for x, y in points]
        ImageDraw.Draw(image).polygon(mapped, fill=255)
        return np.array(image) > 0

    # --- Saída -----------------------------------------------------------------

    def render(self, outline: bool = True) -> tuple[np.ndarray, tuple[int, int]]:
        """Devolve (RGBA recortado, âncora): o pixel do chão sob o centro da base."""
        pad = 1
        rgba = np.zeros((self.height + pad * 2, self.width + pad * 2, 4), dtype=np.uint8)
        body = rgba[pad:-pad, pad:-pad]
        for index, name in enumerate(RAMP_NAMES):
            mask = self.material == index
            if not mask.any():
                continue
            ramp = np.array(RAMPS[name], dtype=np.float64)
            color = ramp[np.clip(self.tone[mask], 0, len(ramp) - 1)]
            color = np.where(self.far[mask][:, None], color * FAR_TINT, color)
            body[mask, :3] = color.astype(np.uint8)
            body[mask, 3] = 255
        if outline:
            solid = rgba[..., 3] > 0
            near = np.zeros_like(solid)
            near[1:] |= solid[:-1]
            near[:-1] |= solid[1:]
            near[:, 1:] |= solid[:, :-1]
            near[:, :-1] |= solid[:, 1:]
            rim = near & ~solid
            rim[-pad:] = False  # sem contorno embaixo: a peça assenta no chão
            rgba[rim] = (*OUTLINE, 255)
        return crop_to_content(rgba, (self.width // 2 + pad, self.height + pad))


# --- Formas (máscaras a partir de X, Y) ----------------------------------------------

def edges(mask: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Bordas de uma máscara: (iluminada = cima/esquerda, sombreada = baixo/direita)."""
    padded = np.pad(mask, 1)
    up, down = padded[:-2, 1:-1], padded[2:, 1:-1]
    left, right = padded[1:-1, :-2], padded[1:-1, 2:]
    lit = mask & (~up | ~left)
    shaded = mask & (~down | ~right) & ~lit
    return lit, shaded


def rect(sprite: Sprite, x0: float, x1: float, y0: float, y1: float) -> np.ndarray:
    return (sprite.X >= x0) & (sprite.X < x1) & (sprite.Y >= y0) & (sprite.Y < y1)


def ellipse(sprite: Sprite, cx: float, cy: float, rx: float, ry: float) -> np.ndarray:
    return ((sprite.X - cx) / rx) ** 2 + ((sprite.Y - cy) / ry) ** 2 <= 1.0


def capsule(sprite: Sprite, a: tuple[float, float], b: tuple[float, float], r0: float, r1: float | None = None) -> np.ndarray:
    """Segmento grosso de ``a`` a ``b``; o raio pode afinar de ``r0`` para ``r1``."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    length = dx * dx + dy * dy or 1.0
    t = np.clip(((sprite.X - a[0]) * dx + (sprite.Y - a[1]) * dy) / length, 0, 1)
    distance = np.hypot(sprite.X - a[0] - t * dx, sprite.Y - a[1] - t * dy)
    radius = r0 if r1 is None else r0 + (r1 - r0) * t
    return distance <= radius


def roundness(sprite: Sprite, cx: float, half: float, strength: float = 2.0) -> np.ndarray:
    """Variação de tom de um volume cilíndrico de eixo vertical: claro à esquerda."""
    t = np.clip((sprite.X - cx) / half, -1, 1)
    return np.round(-t * strength + 0.3).astype(np.int16)


def tilted(sprite: Sprite, degrees: float, pivot: tuple[float, float] = (0.0, 0.0)) -> Sprite:
    """Cópia das coordenadas da peça giradas em torno de ``pivot``.

    Formas desenhadas com a cópia saem inclinadas na peça original (as duas
    dividem os mesmos pixels).
    """
    angle = np.radians(degrees)
    view = Sprite.__new__(Sprite)
    view.__dict__.update(sprite.__dict__)
    dx, dy = sprite.X - pivot[0], sprite.Y - pivot[1]
    view.X = pivot[0] + dx * np.cos(angle) + dy * np.sin(angle)
    view.Y = pivot[1] - dx * np.sin(angle) + dy * np.cos(angle)
    return view
