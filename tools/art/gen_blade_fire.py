"""Lâmina em chamas: folha de fogo que o jogo desenha por cima do herói.

Lê a folha do herói (PNG + JSON), acha o aço de cada quadro (a espada e o
rastro de corte que já vêm desenhados) e pinta por cima uma versão em brasa,
com labaredas subindo da lâmina. O personagem não é redesenhado: a folha
dele fica intacta e esta sai ao lado, só com o fogo.

Saída (assets/sprites/heroes/<heroi>_fire.png + .json):
- colunas = quadros das animações de ANIMATIONS, na ordem, em faixas de até
  WRAP colunas ("wrap" no JSON; cada faixa tem PHASES linhas);
- linhas = PHASES momentos da labareda (o jogo troca de linha para o fogo
  tremer mesmo com o quadro do herói parado);
- o quadro tem o mesmo tamanho e pivô da folha do herói;
- "centers" no JSON: o meio da lâmina em cada coluna ([-1, -1] = sem lâmina),
  de onde saem a luz e as fagulhas.

Rodar de novo sempre que a folha do herói mudar:
    python tools/art/gen_blade_fire.py [heroi]
"""
from __future__ import annotations

import json
import sys

import numpy as np
from PIL import Image

from common import ASSETS, RAMPS, hash2, save_json, save_png

#: Animações que podem tocar com a lâmina acesa (golpes e poses de habilidade).
ANIMATIONS = ("attack_1", "attack_2", "attack_3", "attack_run", "attack_air",
              "skill_spin", "skill_charge", "skill_sheath", "skill_plunge",
              # Golpes fortes e fecho da corrente aérea (a lâmina acende no Forte).
              "attack_thrust", "attack_launch", "attack_riposte", "attack_slam", "attack_sweep",
              "attack_air_3", "attack_hammer", "attack_air_rise", "attack_up", "attack_down", "attack_down_air",
              # Peças de combo (Contrafogo, Passo de Cinza, Sete Covas).
              "skill_backdraft", "skill_backdraft_air", "skill_ash_step", "skill_ash_step_air",
              "skill_graves_cut_a", "skill_graves_cut_b", "skill_graves_cut_air_a", "skill_graves_cut_air_b",
              "skill_graves_end", "attack_spin", "attack_rise", "attack_stake")
#: Quadros que ficam SEM labareda: o rastro reto do golpe viraria uma barra
#: comprida de fogo atravessando o herói (o rastro continua lá, em aço).
COLD: dict[str, tuple[int, ...]] = {}
#: Rastro gordo: a quantos px da beirada o fogo esfria um degrau (o sombreado do rastro continua).
FAT_COOL = (3, 7)
#: Momentos da labareda por quadro do herói.
PHASES = 4
#: Máximo de colunas por faixa da folha ("wrap" no JSON).
WRAP = 48
#: Altura máxima (px) da labareda acima do aço.
REACH = 11
#: Menor tamanho (px) de uma mancha de aço para contar como lâmina: o cabelo
#: e a barba grisalhos do herói são menores e ficam de fora.
MIN_EXTENT = 10
#: Área (px) a partir da qual a mancha conta mesmo sem ser fina: o leque do corte.
BIG_AREA = 260


def steel_mask(rgba: np.ndarray) -> np.ndarray:
    """Pixels de aço claro: pouco saturados e luminosos."""
    rgb = rgba[..., :3].astype(float) / 255.0
    high = rgb.max(axis=2)
    low = rgb.min(axis=2)
    saturation = np.where(high > 0, (high - low) / np.maximum(high, 1e-6), 0)
    # O aço é frio (azul >= vermelho); pele e couro puxam para o quente.
    cool = rgb[..., 2] >= rgb[..., 0] - 0.02
    return (rgba[..., 3] > 0) & (high > 0.40) & (saturation < 0.26) & cool


def components(mask: np.ndarray) -> list[np.ndarray]:
    """Manchas ligadas (8 vizinhos) de ``mask``, como listas de (y, x)."""
    seen = np.zeros_like(mask)
    found = []
    height, width = mask.shape
    for start in zip(*np.nonzero(mask)):
        if seen[start]:
            continue
        stack = [start]
        seen[start] = True
        cells = []
        while stack:
            y, x = stack.pop()
            cells.append((y, x))
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    ny, nx = y + dy, x + dx
                    if 0 <= ny < height and 0 <= nx < width and mask[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        stack.append((ny, nx))
        found.append(np.array(cells))
    return found


def blade_mask(rgba: np.ndarray) -> np.ndarray:
    """Só a lâmina (e o rastro do corte): manchas de aço compridas e finas,
    ou grandes. O cabelo e a barba grisalhos são manchas curtas e cheias."""
    steel = steel_mask(rgba)
    # Fecha buracos de 1 px (o sulco escuro no meio da espada).
    grown = steel.copy()
    grown[1:, :] |= steel[:-1, :]
    grown[:-1, :] |= steel[1:, :]
    grown[:, 1:] |= steel[:, :-1]
    grown[:, :-1] |= steel[:, 1:]
    grown &= rgba[..., 3] > 0
    blade = np.zeros_like(steel)
    for cells in components(grown):
        if len(cells) < MIN_EXTENT:
            continue
        # Comprimento e largura da mancha pelos eixos principais.
        spread = np.sqrt(np.maximum(np.linalg.eigvalsh(np.cov(cells.T.astype(float))), 1e-6))
        length, thickness = spread[1] * 3.46, spread[0] * 3.46
        if length >= MIN_EXTENT and (length >= thickness * 3.0 or len(cells) >= BIG_AREA):
            blade[cells[:, 0], cells[:, 1]] = True
    return blade & steel


def fire_cell(rgba: np.ndarray, blade: np.ndarray, phase: int, seed: int) -> np.ndarray:
    """Um quadro de fogo: o aço em brasa e línguas de chama subindo dele.

    Cada língua nasce num pixel da borda do aço (sempre o mesmo, em todos os
    momentos), sobe afinando e balança: de um momento para o outro só mudam a
    altura e a curva, e é isso que faz o fogo tremer em vez de piscar."""
    height, width = blade.shape
    cell = np.zeros((height, width, 4), dtype=np.uint8)
    if not blade.any():
        return cell
    ramp = RAMPS["fire"]
    heat = np.zeros((height, width))
    sparks = []
    # Borda de cima do aço: pixels sem aço logo acima.
    above = np.zeros_like(blade)
    above[1:, :] = blade[:-1, :]
    for y, x in zip(*np.nonzero(blade & ~above)):
        pick = float(hash2(x, y, seed))
        if pick > 0.42:
            continue
        tall = (0.45 + 0.55 * float(hash2(x, y, seed + 1))) * REACH
        tall *= 0.62 + 0.38 * np.sin(phase * np.pi / 2 + pick * 40.0)
        base = 1.2 + 1.3 * float(hash2(x, y, seed + 2))
        lean = (float(hash2(x, y, seed + 3)) - 0.5) * 3.0
        wave = float(hash2(x, y, seed + 4)) * 6.28
        steps = int(round(tall))
        for rise in range(steps + 1):
            along = min(rise / max(tall, 1.0), 1.0)
            cx = x + lean * along + np.sin(rise * 0.7 + wave + phase * 1.6) * 1.1 * along
            half = base * (1.0 - along) ** 0.8
            for px in range(int(np.floor(cx - half)), int(np.ceil(cx + half)) + 1):
                py = y - rise
                if 0 <= px < width and 0 <= py < height and abs(px - cx) <= max(half, 0.5):
                    warm = (1.0 - along) * (1.0 - 0.35 * abs(px - cx) / max(half, 0.5))
                    heat[py, px] = max(heat[py, px], 0.24 + 0.76 * warm)
        # Fagulha solta acima da ponta, só em alguns momentos.
        if float(hash2(x + phase * 17, y, seed + 5)) < 0.3:
            sparks.append((y - steps - 2 - phase % 2, int(round(x + lean))))
    # Um pixel de brasa em volta do aço, para a lâmina ficar gorda de fogo.
    halo = blade.copy()
    halo[1:, :] |= blade[:-1, :]
    halo[:-1, :] |= blade[1:, :]
    halo[:, 1:] |= blade[:, :-1]
    halo[:, :-1] |= blade[:, 1:]
    heat = np.maximum(heat, halo * 0.5)
    body = heat > 0.20
    edge = np.zeros_like(body)
    edge[1:, :] |= body[:-1, :]
    edge[:-1, :] |= body[1:, :]
    edge[:, 1:] |= body[:, :-1]
    edge[:, :-1] |= body[:, 1:]
    edge &= ~body
    cell[edge, :3] = ramp[1]
    cell[edge, 3] = 255
    for threshold, tone in ((0.20, 2), (0.36, 3), (0.55, 4), (0.78, 5)):
        mask = body & (heat > threshold)
        cell[mask, :3] = ramp[tone]
        cell[mask, 3] = 255
    for y, x in sparks:
        if 0 <= y < height and 0 <= x < width and cell[y, x, 3] == 0:
            cell[y, x] = (*ramp[5], 255)
    # O aço em si vira metal incandescente, guardando o sombreado original.
    light = rgba[..., :3].max(axis=2).astype(float) / 255.0
    cell[blade & (light <= 0.62), :3] = ramp[4]
    cell[blade & (light > 0.62), :3] = ramp[5]
    cell[blade & (light > 0.80), :3] = ramp[6]
    # Rastro gordo (o leque de um corte): só a beirada fica branca de quente;
    # para dentro o fogo esfria em degraus, senão vira uma chapa amarela lisa.
    depth = np.zeros(blade.shape, dtype=int)
    core = blade.copy()
    for _ in range(FAT_COOL[-1]):
        shrunk = core.copy()
        shrunk[1:, :] &= core[:-1, :]
        shrunk[:-1, :] &= core[1:, :]
        shrunk[:, 1:] &= core[:, :-1]
        shrunk[:, :-1] &= core[:, 1:]
        shrunk[0, :] = shrunk[-1, :] = False
        shrunk[:, 0] = shrunk[:, -1] = False
        core = shrunk
        depth += core
    tone = np.where(light > 0.80, 6, np.where(light > 0.62, 5, 4))
    for deep in FAT_COOL:
        tone = tone - (depth >= deep)
    tone = np.maximum(tone, 3)
    inner = blade & (depth >= FAT_COOL[0])
    cell[inner, :3] = np.array(ramp)[tone[inner]][:, :3]
    cell[blade, 3] = 255
    return cell


def build(hero: str) -> None:
    base = ASSETS / "sprites" / "heroes" / hero
    info = json.loads(base.with_suffix(".json").read_text())
    sheet = np.array(Image.open(base.with_suffix(".png")).convert("RGBA"))
    width, height = info["frame"]
    wrap = info.get("wrap", 0) or sheet.shape[1] // width
    names = [name for name in ANIMATIONS if name in info["animations"]]
    total = sum(info["animations"][name]["count"] for name in names)
    # Folha em faixas de até WRAP colunas (placas de vídeo limitam a largura
    # da textura): cada faixa tem PHASES linhas.
    bands = (total + WRAP - 1) // WRAP
    out = np.zeros((height * PHASES * bands, width * min(total, WRAP), 4), dtype=np.uint8)
    starts = {}
    centers = []
    column = 0
    for name in names:
        animation = info["animations"][name]
        starts[name] = column
        for index in range(animation["count"]):
            source = animation["start"] + index
            x, y = (source % wrap) * width, (source // wrap) * height
            frame = sheet[y:y + height, x:x + width]
            blade = blade_mask(frame)
            if index in COLD.get(name, ()):
                blade[:] = False
            ys, xs = np.nonzero(blade)
            centers.append([int(xs.mean()), int(ys.mean())] if len(xs) else [-1, -1])
            cell_x, band = (column % WRAP) * width, column // WRAP
            for phase in range(PHASES):
                row = (band * PHASES + phase) * height
                out[row:row + height, cell_x:cell_x + width] = fire_cell(frame, blade, phase, seed=column * 13 + 5)
            column += 1
    save_png(out, base.parent / f"{hero}_fire.png")
    save_json({"frame": [width, height], "phases": PHASES, "wrap": WRAP, "animations": starts, "centers": centers}, base.parent / f"{hero}_fire.json")


if __name__ == "__main__":
    build(sys.argv[1] if len(sys.argv) > 1 else "wanderer")
