"""Assenta no chão o pé que o PixelLab desenha flutuando.

O PixelLab gera os personagens com um resto de três quartos: o pé de trás (ou
o da frente) sai uns pixels mais alto que o outro. Com o pé mais baixo na
linha do pivô, o mais alto parece pairar acima do chão (Italo, 2026-12-16,
no Carrasco; o mesmo defeito, menor, no Coveiro, na Carcaça e no Vigia).

Cada pé que termina até ``gap`` px acima da linha do chão desce até ela: as
colunas dele são empurradas para baixo, e a linha ``stretch`` px acima do
chão se repete para esticar o cano da perna. Nada além das colunas do pé
muda; o desenho continua o mesmo.

Configurado no ``meta.json`` do personagem e aplicado pelo ``pack_frames.py``
na hora de montar a folha (os PNGs de ``art_src`` ficam como saíram do
importador, e montar de novo não muda nada)::

    "plant_feet": {"zone": 6, "gap": 4, "stretch": 9,
                   "animations": ["idle", "windup", ...]}

- ``zone``: até quantos px acima do chão o fundo de uma coluna ainda conta
  como pé. Coluna de perna, pano ou arma que termina mais alto separa um pé
  do outro.
- ``gap``: maior distância do chão que ainda é corrigida (pé erguido de
  propósito fica mais alto que isso).
- ``stretch``: altura, acima do chão, da linha que se repete.
- ``min_width`` (opcional): pé mais estreito que isso é garra, ponta de
  arma ou terra, e fica como está.
- ``columns`` (opcional): [primeira, última] coluna onde ficam os pés.
- ``feet`` (opcional): [[primeira, última], ...] colunas fixas de cada pé,
  para quem não mexe os pés nos golpes e tem pá, terra ou rastro encostando
  neles (o Coveiro). Sem isso os pés são achados em cada quadro.
- ``keep`` (opcional): {animação: [quadros]} com pé erguido de propósito
  (tropeço, passo) que ficam como estão.
- ``animations``: só estas animações (passada, pulo, queda e morte têm pé no
  ar de propósito e ficam de fora).
"""
from __future__ import annotations

import numpy as np

#: Opacidade a partir da qual um pixel conta como desenho.
SOLID = 40
#: Pé mais estreito que isso é ponta de arma ou migalha, não pé.
MIN_WIDTH = 3
#: Salto no fundo de duas colunas vizinhas que separa o pé do que encosta nele.
STEP = 3


def foot_spans(pixels: np.ndarray, ground: int, zone: int, min_width: int = MIN_WIDTH,
               columns: tuple[int, int] | None = None) -> list[tuple[int, int, int]]:
    """Pés do quadro: (primeira coluna, última coluna, linha mais baixa).

    ``ground`` é a linha do pivô; o pé assentado termina em ``ground - 1``.
    """
    solid = pixels[..., 3] > SOLID
    limit = min(ground + 4, solid.shape[0])
    lowest = np.full(solid.shape[1], -1)
    for x in range(solid.shape[1]):
        rows = np.flatnonzero(solid[:limit, x])
        if rows.size and rows[-1] >= ground - 1 - zone:
            lowest[x] = rows[-1]
    spans, x = [], 0
    while x < lowest.size:
        if lowest[x] < 0:
            x += 1
            continue
        end = x
        # Sola é chata: um salto de STEP px no fundo é outra coisa encostada
        # no pé (pá, terra, rastro do golpe), que fica de fora.
        while end + 1 < lowest.size and lowest[end + 1] >= 0 and abs(int(lowest[end + 1]) - int(lowest[end])) < STEP:
            end += 1
        inside = columns is None or (x >= columns[0] and end <= columns[1])
        if end - x + 1 >= min_width and inside:
            spans.append((x, end, int(lowest[x:end + 1].max())))
        x = end + 1
    return spans


def fixed_spans(pixels: np.ndarray, ground: int, zone: int, feet: list) -> list[tuple[int, int, int]]:
    """Pés em colunas fixas (personagem que não mexe os pés nos golpes).

    O fundo do pé é o mais comum entre as colunas dele: terra, pá ou rastro
    de golpe encostado embaixo de uma parte do pé não enganam a medida.
    """
    solid = pixels[..., 3] > SOLID
    limit = min(ground + 4, solid.shape[0])
    spans = []
    for first, last in feet:
        bottoms = []
        for x in range(first, last + 1):
            rows = np.flatnonzero(solid[:limit, x])
            if rows.size and rows[-1] >= ground - 1 - zone:
                bottoms.append(int(rows[-1]))
        if bottoms:
            values, counts = np.unique(bottoms, return_counts=True)
            spans.append((first, last, int(values[counts.argmax()])))
    return spans


def plant(pixels: np.ndarray, ground: int, zone: int, gap: int, stretch: int, min_width: int = MIN_WIDTH,
          columns: tuple[int, int] | None = None, feet: list | None = None) -> np.ndarray:
    """O quadro com cada pé flutuante (até ``gap`` px) descido até o chão."""
    out = pixels.copy()
    top = ground - stretch
    spans = fixed_spans(pixels, ground, zone, feet) if feet else foot_spans(pixels, ground, zone, min_width, columns)
    for first, last, low in spans:
        lift = ground - 1 - low
        if not 1 <= lift <= gap:
            continue
        columns = slice(first, last + 1)
        out[top + lift:ground, columns] = pixels[top:ground - lift, columns]
        out[top:top + lift, columns] = pixels[top, columns]
    return out


def plant_frames(frames: list[np.ndarray], ground: int, config: dict, animation: str = "") -> list[np.ndarray]:
    columns = tuple(config["columns"]) if "columns" in config else None
    keep = set(config.get("keep", {}).get(animation, ()))
    return [frame if index in keep else
            plant(frame, ground, int(config["zone"]), int(config["gap"]), int(config["stretch"]),
                  int(config.get("min_width", MIN_WIDTH)), columns, config.get("feet"))
            for index, frame in enumerate(frames)]
