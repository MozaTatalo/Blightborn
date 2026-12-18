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
#: animação do jogo -> (pasta bruta, quadros usados, fases [preparo, golpe, volta], pés no chão).
#: Pés no chão: True/False, ou os quadros (da animação) que estão no chão, quando só parte dela é no ar.
ANIMATIONS: dict[str, tuple[str, list[int], list[int], bool | range]] = {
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
    # --- Golpes que usavam animação emprestada (16 quadros, regra de fluidez) ---
    # Giro (Z Z → Forte): arma torcendo o tronco, dá a volta inteira com a
    # lâmina na altura do peito e sai do giro num segundo corte largo.
    "attack_spin": ("heavy_spin", [2, 4, 6, 7, 8, 10, 11, 12, 13, 14, 15, 16], [3, 6, 3], True),
    # Corte que sobe (↑ + Forte): agacha, sobe rasgando do chão até acima da
    # cabeça e fica esticado no ar (o resto da volta é a pose de ar do jogo).
    "attack_rise": ("heavy_rise", [2, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13], [3, 3, 5], range(0, 5)),
    # Estaca (↓ + Forte no ar): vira a lâmina para baixo no ar; a queda é a
    # pose attack_down_air; do pouso em diante, cravado de joelho e levanta.
    "attack_stake": ("air_stake", [1, 2, 3, 7, 8, 9, 10, 12, 14, 15, 16], [3, 1, 7], range(3, 11)),
    # 1º corte no ar (Z no ar): arma atrás do ombro, corta de lado e volta à
    # pose de ar, onde o 2º corte (e ele mesmo, depois do salto) começa.
    "attack_air_1": ("air_1", [2, 4, 6, 7, 8, 9, 11, 13, 16], [2, 1, 6], False),
    # --- Peças de combo (docs/04_Sistemas/Habilidades no Combo.md) ---
    # 2ª leva, 16 quadros por golpe (pastas _f): mais desenhos intermediários e
    # um corte emendando no outro (o Italo achou a 1ª com cara de "slides").
    # A · Contrafogo: arma por trás do ombro, lança a lâmina (o gancho vai),
    # segura o braço esticado e arranca de volta com o corpo todo deitado.
    "skill_backdraft": ("backdraft_f", [1, 2, 3, 4, 5, 6, 7, 9, 10, 11, 12, 13, 14, 15, 16], [3, 3, 9], True),
    "skill_backdraft_air": ("backdraft_air_f", [1, 2, 4, 5, 6, 8, 10, 11, 12, 13, 14, 15, 16], [3, 3, 7], False),
    # S · Passo de Cinza: desenrola do agachado, rasga um arco só até acima da
    # cabeça saindo do chão, paira um instante e pousa.
    "skill_ash_step": ("ash_step_f", [1, 2, 3, 4, 5, 6, 7, 9, 10, 11, 12, 14, 16], [2, 3, 8], True),
    "skill_ash_step_air": ("ash_step_air_f", [1, 3, 4, 5, 6, 7, 9, 11, 13, 15], [2, 3, 5], False),
    # D · Sete Covas: um oito contínuo. O corte A desce e acaba embaixo; o B
    # começa embaixo, sobe e acaba armado em cima, onde o A começa.
    "skill_graves_cut_a": ("graves_cuts_f", [13, 14, 15, 16, 1, 2], [2, 2, 2], True),
    "skill_graves_cut_b": ("graves_cuts_f", [3, 8, 9, 10, 11, 12], [2, 2, 2], True),
    "skill_graves_cut_air_a": ("graves_cuts_air_f", [2, 3, 4, 5, 6], [2, 2, 1], False),
    "skill_graves_cut_air_b": ("graves_cuts_air_f", [8, 9, 10, 11, 12], [1, 2, 2], False),
    # O fecho: vira a lâmina para baixo, ergue, crava de joelho e a capa assenta.
    "skill_graves_end": ("graves_end_f", [1, 3, 5, 7, 8, 9, 10, 11, 12, 13, 14, 16], [4, 2, 6], True),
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
            if grounded is True or (not isinstance(grounded, bool) and index in grounded):
                image = _grounded(image)
            image.save(folder / f"{index:02d}.png")
            rows = np.nonzero(np.array(image)[..., 3].max(axis=1) > 40)[0]
            lowest.append(int(rows[-1]) if rows.size else -1)
        meta["animations"][name] = {"phases": phases}
        # Habilidade: os quadros seguem as fases da batida (como os golpes),
        # não o fps da folha. Sem isto o jogo mostra só os primeiros quadros.
        if name.startswith("skill_"):
            meta["animations"][name]["beat"] = True
        print(f"{name}: {len(frames)} quadros, linha mais baixa por quadro {lowest}")
    meta_path.write_text(json.dumps(meta, indent=2) + "\n")


if __name__ == "__main__":
    main()
