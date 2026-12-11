"""Portão levadiço das raids, animado a partir do portão do PixelLab.

Parte de ``props_pixellab/gate_cistern.png`` (o portão de arco com a grade
erguida e o sarilho ao lado) e gera:

- ``props_pixellab/gate_raid.png``: a fachada sem a grade (o vão vazio);
- ``props_pixellab/gate_raid_shut.png``: a fachada com a grade no chão (a
  porta por onde se chegou, que fecha atrás do grupo);
- ``assets/stage/raid_gate.png``: a folha da grade sozinha, FRAMES quadros
  do tamanho da fachada, da grade no chão (0) à grade erguida (último, igual
  ao desenho original). ``RoomGate`` desenha o quadro por cima da fachada.

A grade é a do próprio desenho: as barras são repetidas para cima e as
pontas de baixo são as originais; ela só desliza dentro do vão do arco.

Uso: python tools/art/gen_raid_gate.py   (antes de gen_props.py)
"""
from pathlib import Path

import numpy as np
from PIL import Image

from gen_props import PIXELLAB, PIXELLAB_SCALE, _shrink

ROOT = Path(__file__).resolve().parents[2]
SOURCE = "gate_cistern"
FRAMES = 10
## No desenho original (168x167): o vão vai destas colunas...
OPEN_X = (50, 118)
## ...as barras inteiras estão nestas linhas, a travessa e as pontas nestas.
BAR_ROWS = (64, 76)
TIP_ROWS = (76, 91)
## Abaixo desta linha o que é ferrugem é o sarilho, não a grade.
GRILLE_BOTTOM = 92
DARK = np.array([6, 6, 10, 255], dtype=np.uint8)


def _is_dark(p: np.ndarray) -> np.ndarray:
    return (p[..., 3] > 127) & (p[..., :3].astype(int).sum(axis=-1) < 45)


def _opening(art: np.ndarray, floor: int) -> np.ndarray:
    """O vão do arco. As barras têm a cor da pedra, então ele é achado pela
    forma: as colunas escuras embaixo e, em cada uma, até onde o breu sobe
    entre as barras (as colunas de barra herdam a altura das vizinhas)."""
    dark = _is_dark(art)
    columns = [x for x in range(*OPEN_X) if dark[GRILLE_BOTTOM + 30:floor - 4, x].mean() > 0.9]
    tops = {}
    for x in columns:
        last, y = GRILLE_BOTTOM, GRILLE_BOTTOM
        while y > 0 and last - y < 8:
            if dark[y, x]:
                last = y
            y -= 1
        tops[x] = last
    mask = np.zeros(art.shape[:2], dtype=bool)
    for x in columns:
        top = min(tops.get(n, floor) for n in range(x - 4, x + 5))
        # O arco não sobe mais que as vizinhas deixam nas pontas.
        mask[top:floor, x] = True
    return mask


def main() -> None:
    art = np.asarray(Image.open(PIXELLAB / f"{SOURCE}.png").convert("RGBA")).copy()
    height = art.shape[0]
    floor = int(np.where(art[..., 3].max(axis=1) > 127)[0].max()) + 1
    mask = _opening(art, floor)
    grille_px = mask & ~_is_dark(art)
    grille_px[GRILLE_BOTTOM:] = False
    bare = art.copy()
    bare[grille_px] = DARK
    # A grade inteira: as pontas originais embaixo e as barras repetidas acima.
    top = int(np.where(mask.any(axis=1))[0].min())
    span = floor - top
    grille = np.zeros((span, art.shape[1], 4), dtype=np.uint8)
    tips = np.where(grille_px[TIP_ROWS[0]:TIP_ROWS[1], :, None], art[TIP_ROWS[0]:TIP_ROWS[1]], 0)
    tip_h = tips.shape[0]
    grille[span - tip_h:] = tips
    bars = np.where(grille_px[BAR_ROWS[0]:BAR_ROWS[1], :, None], art[BAR_ROWS[0]:BAR_ROWS[1]], 0)
    rail_row = TIP_ROWS[0] + int(grille_px[TIP_ROWS[0]:TIP_ROWS[1]].sum(axis=1).argmax())
    rail = np.where(grille_px[rail_row - 1:rail_row + 2, :, None], art[rail_row - 1:rail_row + 2], 0)
    y = span - tip_h
    step = 0
    while y > 0:
        take = min(bars.shape[0], y)
        grille[y - take:y] = bars[bars.shape[0] - take:]
        y -= take
        step += 1
        if step % 2 == 0 and y > 3:  # uma travessa a cada dois lances
            grille[y - 3:y] = np.where(rail[..., 3:4] > 0, rail, grille[y - 3:y])
            y -= 3
    travel = floor - TIP_ROWS[1]

    def placed(raised: int) -> np.ndarray:
        """A fachada com a grade erguida [raised] px (0 = no chão)."""
        frame = bare.copy()
        for gy in range(span):
            y = top + gy - raised
            if y < 0 or y >= height:
                continue
            row = grille[gy]
            put = (row[..., 3] > 0) & mask[y]
            frame[y][put] = row[put]
        return frame

    box = Image.fromarray((art[..., 3] > 127).astype(np.uint8) * 255).getbbox()
    factor = PIXELLAB_SCALE.get(SOURCE, 1.0)
    Image.fromarray(bare).save(PIXELLAB / "gate_raid.png")
    Image.fromarray(placed(0)).save(PIXELLAB / "gate_raid_shut.png")
    small_bare = np.asarray(_shrink(Image.fromarray(bare).crop(box), factor))
    small_mask = np.asarray(Image.fromarray(mask.astype(np.uint8) * 255).crop(box).resize(
        (small_bare.shape[1], small_bare.shape[0]), Image.BOX)) > 100
    sheet = np.zeros((small_bare.shape[0], small_bare.shape[1] * FRAMES, 4), dtype=np.uint8)
    for index in range(FRAMES):
        raised = round(travel * index / (FRAMES - 1))
        small = np.asarray(_shrink(Image.fromarray(placed(raised)).crop(box), factor))
        keep = small_mask & (small[..., :3].astype(int).sum(axis=-1) > 60)
        cell = np.where(keep[..., None], small, 0)
        sheet[:, index * small_bare.shape[1]:(index + 1) * small_bare.shape[1]] = cell
    Image.fromarray(sheet).save(ROOT / "assets" / "stage" / "raid_gate.png")
    print(f"vão {OPEN_X}, topo {top}, piso {floor}, curso {travel} px, quadro {small_bare.shape[1]}x{small_bare.shape[0]}")


if __name__ == "__main__":
    main()
