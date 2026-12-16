"""Monta as animações do Carrasco a partir dos quadros do PixelLab.

    python tools/art/import_executioner.py
    python tools/art/pack_frames.py enemies/executioner

Quadros brutos em tools/art/pixellab_raw/executioner/<animação>/NN.png
(personagem PixelLab "Carrasco v2 (chefe)" 87a1609e-2ce1-4852-bf8a-76eb76e7338e,
168 px, vista lateral, só "east"; tela 224x224, pés na linha 186).

Os nomes do jogo reaproveitam os que já viajam na rede:
- machadada no cepo = slam_windup / slam_strike / slam_recover;
- ceifada rasteira = windup / strike / recover (o golpe comum; "reap":
  machado atrás, baixo, e varre o chão para a frente; pula-se por cima);
- laço = spit_windup (tira a forca do pescoço e gira) / spit_mid (arremessa
  para a frente e para baixo; "lasso2"). Da mão em diante a corda é do jogo
  ([LassoRope]): nos quadros de braço estendido ela é apagada aqui;
- sentença = raise (aponta e julga).

Em cada quadro só fica o maior pedaço do desenho (o PixelLab pinta sangue
e faíscas soltas no dano) e o vermelho vivo do sangue desenhado é apagado:
no jogo o sangue é efeito.
"""
from __future__ import annotations

import json
import shutil
from collections import deque

import numpy as np
from PIL import Image

from common import ROOT

TARGET = ROOT / "art_src" / "enemies" / "executioner"
RAW = ROOT / "tools" / "art" / "pixellab_raw" / "executioner"
#: Pivô: meio dos pés, uma linha abaixo das botas.
PIVOT = [90, 186]

#: animação do jogo -> (pasta de origem, quadros, meta).
ANIMATIONS = {
    "idle": ("idle", range(8), {"fps": 6}),
    "chase": ("chase", range(1, 9), {"fps": 8}),
    "slam_windup": ("cleave", [0, 1, 2, 3, 4], {"fps": 6, "loop": False}),
    "slam_strike": ("cleave", [5, 6], {"fps": 14, "loop": False}),
    "slam_recover": ("cleave", [7, 8, 9, 10, 11], {"fps": 7, "loop": False}),
    "windup": ("reap", [1, 3, 5, 6], {"fps": 8, "loop": False}),
    "strike": ("reap", [7, 8], {"fps": 16, "loop": False}),
    "recover": ("reap", [9, 10, 11], {"fps": 8, "loop": False}),
    "spit_windup": ("lasso2", [0, 1, 2, 3, 4, 5, 6, 7], {"fps": 10, "loop": False}),
    "spit_mid": ("lasso2", [8, 9, 10, 11], {"fps": 12, "loop": False}),
    "raise": ("sentence", range(8), {"fps": 7, "loop": False}),
    "stagger": ("stagger", range(4), {"fps": 10, "loop": False}),
    # Fase 2: a virada (a mesma pose da Sentença) e o Enforcar ("hoist_out":
    # braço estendido à frente, o enforcado pende do punho). A corda do
    # punho para baixo é do jogo ([NooseRope]).
    "rage": ("sentence", range(8), {"fps": 7, "loop": False}),
    "hoist": ("hoist", [1, 2], {"fps": 8, "loop": False}),
    "hoist_hold": ("hoist", [3, 4, 5, 6, 7], {"fps": 6, "loop": True}),
    "yank": ("hoist", [2, 1, 0], {"fps": 10, "loop": False}),
    "dead": ("dead", range(12), {"fps": 9, "loop": False}),
}

#: Laço: quadros (da origem) com o braço já estendido e a ponta da mão
#: (tela de 224). A corda desenhada dali para a frente sai: a do jogo estica
#: até onde o herói está.
LASSO_TAUT = (9, 10, 11)
LASSO_HAND = (187, 118)

#: Enforcar: altura do punho (linha, tela de 224) em cada quadro de "hoist".
#: A corda desenhada é cortada logo abaixo dele (o resto cai fora como
#: pedaço solto) a partir de HOIST_ROPE_X.
#: Os brutos vêm em tela de 256 de largura: a de 224 é o miolo (HOIST_CROP).
HOIST_FIST_Y = {0: 104, 1: 86, 2: 72, 3: 74, 4: 74, 5: 74, 6: 74, 7: 74}
HOIST_ROPE_X = 164
HOIST_CROP = 16

#: A entrada: pendurado pela própria forca até alguém chegar ("lurk"), corta
#: a corda com o machado, cai e se levanta ("spawn"). Quadros em telas
#: maiores (rope_grab 224x256, rope_drop 236x256): (dx, dy) do recorte.
ROPE_CROP = {"rope_grab": (0, 16), "rope_drop": (6, 16)}
#: Colunas da corda acima do capuz (na tela de 224) e a linha onde ele começa.
ROPE_COLUMNS = (96, 108)
HOOD_TOP = 13
LURK = [("rope_grab", 10), ("rope_grab", 11), ("rope_grab", 12), ("rope_grab", 11)]
#: (origem, quadro, conserto). "fall" = já sem a corda por cima.
SPAWN = [("rope_drop", 0, ""), ("rope_drop", 1, ""), ("rope_drop", 3, "streak"), ("rope_drop", 4, "beam"),
         ("rope_drop", 2, "fall"), ("rope_drop", 6, ""), ("rope_drop", 7, ""), ("rope_drop", 8, ""),
         ("rope_drop", 9, ""), ("rope_drop", 10, ""), ("rope_drop", 11, ""), ("rope_drop", 12, "")]


def largest_piece(pixels: np.ndarray) -> np.ndarray:
    """Apaga tudo o que não encosta no maior pedaço do desenho."""
    solid = pixels[..., 3] > 40
    seen = np.zeros(solid.shape, dtype=bool)
    best: list[tuple[int, int]] = []
    height, width = solid.shape
    for y in range(height):
        for x in range(width):
            if not solid[y, x] or seen[y, x]:
                continue
            piece = []
            queue = deque([(y, x)])
            seen[y, x] = True
            while queue:
                cy, cx = queue.popleft()
                piece.append((cy, cx))
                for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1),
                               (cy - 1, cx - 1), (cy - 1, cx + 1), (cy + 1, cx - 1), (cy + 1, cx + 1)):
                    if 0 <= ny < height and 0 <= nx < width and solid[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        queue.append((ny, nx))
            if len(piece) > len(best):
                best = piece
    keep = np.zeros(solid.shape, dtype=bool)
    for y, x in best:
        keep[y, x] = True
    out = pixels.copy()
    out[~keep] = 0
    return out


def clean(pixels: np.ndarray, keep_loose: bool) -> np.ndarray:
    red = (pixels[..., 0] > 170) & (pixels[..., 1] < 70) & (pixels[..., 2] < 70)
    pixels = pixels.copy()
    pixels[red] = 0
    return pixels if keep_loose else largest_piece(pixels)


#: Pés no chão: o PixelLab desenha a bota de trás uns pixels mais alta (um
#: resto de três quartos) e, com a outra apoiada na linha do pivô, ela parece
#: flutuar (Italo, 2026-12-16). Cada bota (ou o cabo do machado apoiado) que
#: termina até FOOT_GAP px acima do chão desce até ele, esticando o cano.
FOOT_ZONE = 176
FOOT_GAP = 9
FOOT_STRETCH = 170
#: Animações em que um pé no ar é de propósito (passada, queda, morte).
FEET_FREE = ("chase", "dead", "rope_grab", "rope_drop")


def plant_feet(pixels: np.ndarray) -> np.ndarray:
    ground = PIVOT[1]
    solid = pixels[..., 3] > 40
    lowest = np.full(solid.shape[1], -1)
    for x in range(solid.shape[1]):
        rows = np.flatnonzero(solid[:ground + 4, x])
        if rows.size and rows[-1] >= FOOT_ZONE:
            lowest[x] = rows[-1]
    out = pixels.copy()
    x = 0
    while x < lowest.size:
        if lowest[x] < 0:
            x += 1
            continue
        end = x
        while end + 1 < lowest.size and lowest[end + 1] >= 0:
            end += 1
        gap = ground - 1 - int(lowest[x:end + 1].max())
        if 1 <= gap <= FOOT_GAP and end - x >= 2:
            block = pixels[FOOT_STRETCH:ground - gap, x:end + 1].copy()
            out[FOOT_STRETCH + gap:ground, x:end + 1] = block
            out[FOOT_STRETCH:FOOT_STRETCH + gap, x:end + 1] = pixels[FOOT_STRETCH, x:end + 1]
        x = end + 1
    return out


def rope_frame(source: str, frame: int, fix: str = "") -> np.ndarray:
    """Um quadro da entrada pela corda, recortado para a tela de 224 e com
    os enfeites que o PixelLab inventou apagados."""
    dx, dy = ROPE_CROP[source]
    pixels = np.array(Image.open(RAW / source / f"{frame:02d}.png").convert("RGBA"))[dy:dy + 224, dx:dx + 224].copy()
    left, right = ROPE_COLUMNS
    if fix == "streak":
        # Risco de movimento do machado: um traço fino e solto abaixo da lâmina.
        # Vai de (69, 203) a (182, 176) na tela de 224.
        for x in range(55, 190):
            line = 203.0 - (x - 69) * 0.239
            top = int(line) - 5 if x < 146 else 183
            pixels[max(top, 0):int(line) + 6, x] = 0
        # O resto do risco, colado embaixo da lâmina: cor chapada, sem contorno.
        patch = pixels[166:194, 104:162]
        tone = patch[17, 19, :3].astype(int)
        flat = (np.abs(patch[..., :3].astype(int) - tone).sum(axis=2) < 60) & (patch[..., 3] > 0)
        rows, cols = np.indices(flat.shape)
        flat &= rows > 2 + cols * 0.25  # abaixo do fio da lâmina
        patch[flat] = 0
        # E o que sobrou encostado nela: tudo à esquerda do contorno escuro.
        for y in range(168, 190):
            for x in range(128, 162):
                if pixels[y, x, 3] > 0 and int(pixels[y, x, :3].astype(int).sum()) < 70:
                    break
                pixels[y, x] = 0
    elif fix == "beam":
        # Uma viga que o PixelLab desenhou onde o machado bate: sai a madeira,
        # fica o capuz (escuro) e a corda volta, copiada do pendurado.
        top = pixels[:22]
        wood = (top[..., 3] > 0) & (top[..., :3].astype(int).sum(axis=2) > 100)
        top[wood] = 0
        still = np.array(Image.open(RAW / source / "02.png").convert("RGBA"))[dy:dy + 224, dx:dx + 224]
        empty = pixels[:HOOD_TOP + 4, left:right, 3] == 0
        pixels[:HOOD_TOP + 4, left:right][empty] = still[:HOOD_TOP + 4, left:right][empty]
    elif fix == "fall":
        pixels[:HOOD_TOP, left:right] = 0
    return clean(pixels, keep_loose=False)


def main() -> None:
    # Ceifada: uma faixa rente ao chão (dá para pular por cima); a medida
    # automática pegava o capuz, porque ele luta curvado para a frente.
    meta = {"pivot": PIVOT, "strikes": {"strike": [-4, -42, 124, 42]}, "animations": {}}
    for name, (source, frames, info) in ANIMATIONS.items():
        folder = TARGET / name
        if folder.exists():
            shutil.rmtree(folder)
        folder.mkdir(parents=True)
        for index, frame in enumerate(frames):
            pixels = np.array(Image.open(RAW / source / f"{frame:02d}.png").convert("RGBA"))
            # No laço a corda esticada é fina e pode soltar do corpo: fica tudo.
            if source == "lasso2" and frame in LASSO_TAUT:
                pixels[LASSO_HAND[1]:, LASSO_HAND[0]:] = 0
            if source == "hoist":
                pixels = pixels[:, HOIST_CROP:HOIST_CROP + 224].copy()
                cut = HOIST_FIST_Y[frame] + 8
                pixels[cut:cut + 4, HOIST_ROPE_X:] = 0
            pixels = clean(pixels, keep_loose=source in ("lasso2", "dead"))
            if source not in FEET_FREE:
                pixels = plant_feet(pixels)
            Image.fromarray(pixels).save(folder / f"{index:02d}.png")
        meta["animations"][name] = info
    for name, frames, info in (("lurk", [rope_frame(*entry) for entry in LURK], {"fps": 2, "loop": True}),
                               ("spawn", [rope_frame(*entry) for entry in SPAWN], {"fps": 8, "loop": False})):
        folder = TARGET / name
        if folder.exists():
            shutil.rmtree(folder)
        folder.mkdir(parents=True)
        for index, pixels in enumerate(frames):
            Image.fromarray(pixels).save(folder / f"{index:02d}.png")
        meta["animations"][name] = info
    (TARGET / "meta.json").write_text(json.dumps(meta, indent=2) + "\n")
    print(f"Carrasco: {len(ANIMATIONS)} animações em {TARGET.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
