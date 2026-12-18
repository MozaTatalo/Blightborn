"""Põe em art_src as animações próprias dos golpes fortes e do combo aéreo do Aurélio.

    python tools/art/import_combo_moves.py
    python tools/art/pack_frames.py heroes/wanderer
    python tools/art/gen_blade_fire.py wanderer

Lê os quadros brutos do PixelLab (tools/art/pixellab_raw/combo_moves, feitos
por gen_combo_moves.py; já vêm na tela do herói, 180x140, porque partem de
quadros do próprio art_src) e escolhe, para cada animação do jogo, quais
quadros entram e em que fase (preparo, golpe, volta). O quadro 00 de cada
pasta é a entrada (pose de onde o golpe parte) e quase nunca entra: o jogo
já está naquela pose quando o golpe começa.

Duas animações saem do mesmo clipe quando ele tem dois golpes emendados
(air_2: corte de lado e depois corte para baixo), o que já garante o encaixe
de um no outro.
"""
from __future__ import annotations

import json
import shutil

import numpy as np
from PIL import Image

from common import ROOT

TARGET = ROOT / "art_src" / "heroes" / "wanderer"
RAW = ROOT / "tools" / "art" / "pixellab_raw" / "combo_moves"
#: animação do jogo -> (pasta bruta, quadros usados, fases [preparo, golpe, volta], pés no chão)
ANIMATIONS: dict[str, tuple[str, list[int], list[int], bool]] = {
    # Estocada (Forte sozinho): arma a espada no ombro e estoca reto.
    "attack_thrust": ("heavy_thrust_b", [1, 2, 3, 4, 5, 6, 7, 8], [2, 2, 4], True),
    # Lançador (Z → Forte): agacha e sobe a lâmina do chão até acima da cabeça.
    "attack_launch": ("launcher", [1, 2, 3, 4, 5, 6, 7, 8], [3, 2, 3], True),
    # Revide (Z depois da esquiva perfeita): o mesmo corte, já do agachado.
    "attack_riposte": ("launcher", [3, 4, 5, 6, 7, 8], [1, 2, 3], True),
    # Cravada (Z Z Z → Forte, ↓ + Forte): ergue com as duas mãos e bate no chão.
    "attack_slam": ("heavy_slam", [1, 2, 3, 4, 5, 6, 7, 8], [3, 1, 4], True),
    # Arrastão (correndo + Forte): corre baixo e varre de trás para a frente.
    "attack_sweep": ("run_heavy", [1, 2, 3, 4, 5, 6, 8], [2, 2, 3], True),
    # Corrente aérea, 2º e 3º cortes (o 1º é o attack_air de sempre).
    "attack_air_2": ("air_2", [0, 1, 2, 3], [1, 1, 2], False),
    "attack_air_3": ("air_2", [3, 4, 5, 6, 7, 8], [2, 1, 3], False),
    # Martelo (Forte no ar): ergue acima da cabeça e desce com o peso todo.
    "attack_hammer": ("air_hammer", [2, 3, 4, 5, 6, 7, 8], [3, 2, 2], False),
    # Relançar (↑ + Forte no ar): corte que sobe.
    "attack_air_rise": ("air_rise", [1, 2, 3, 4, 6, 8], [1, 2, 3], False),
    # --- Peças de combo (docs/04_Sistemas/Habilidades no Combo.md) ---
    # A · Contrafogo: estoca soltando a meia-lua e rasga a lâmina de volta (o puxão).
    "skill_backdraft": ("backdraft", [1, 2, 3, 4, 5, 6, 7], [1, 1, 5], True),
    "skill_backdraft_air": ("backdraft_air", [2, 3, 4, 5, 6], [1, 2, 2], False),
    # S · Passo de Cinza: reaparece agachado e rasga para cima saindo do chão.
    "skill_ash_step": ("ash_step", [1, 2, 3, 4, 5, 6, 7], [1, 2, 4], True),
    "skill_ash_step_air": ("ash_step_air", [3, 4, 5, 6, 7, 8], [1, 2, 3], False),
    # D · Sete Covas: os cortes secos (um clipe, dois cortes) e a cravada.
    "skill_graves_cut_a": ("graves_cuts", [1, 2, 3], [1, 1, 1], True),
    "skill_graves_cut_b": ("graves_cuts", [5, 6, 7], [1, 1, 1], True),
    "skill_graves_cut_air_a": ("graves_cuts_air_b", [1, 2, 5], [1, 1, 1], False),
    "skill_graves_cut_air_b": ("graves_cuts_air_b", [3, 4, 6], [1, 1, 1], False),
    "skill_graves_end": ("graves_end", [3, 4, 5, 6, 7, 8], [2, 1, 3], True),
}
FEET = 97


def _grounded(frame: Image.Image) -> Image.Image:
    """Corta o que passa do chão (ponta da espada, lascas do impacto)."""
    pixels = np.array(frame.convert("RGBA"))
    pixels[FEET + 1:] = 0
    return Image.fromarray(pixels)


def main() -> None:
    meta_path = TARGET / "meta.json"
    meta = json.loads(meta_path.read_text())
    for name, (source, frames, phases, grounded) in ANIMATIONS.items():
        folder = TARGET / name
        shutil.rmtree(folder, ignore_errors=True)
        folder.mkdir(parents=True)
        lowest = []
        for index, frame in enumerate(frames):
            image = Image.open(RAW / source / f"{frame:02d}.png").convert("RGBA")
            if grounded:
                image = _grounded(image)
            image.save(folder / f"{index:02d}.png")
            rows = np.nonzero(np.array(image)[..., 3].max(axis=1) > 40)[0]
            lowest.append(int(rows[-1]) if rows.size else -1)
        meta["animations"][name] = {"phases": phases}
        print(f"{name}: {len(frames)} quadros, linha mais baixa por quadro {lowest}")
    meta_path.write_text(json.dumps(meta, indent=2) + "\n")


if __name__ == "__main__":
    main()
