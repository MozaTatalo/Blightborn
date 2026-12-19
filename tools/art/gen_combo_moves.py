"""Gera no PixelLab as animações próprias dos golpes fortes e do combo aéreo do Aurélio.

    python tools/art/gen_combo_moves.py [golpe ...] [--take b]

Cada golpe parte de um quadro que já existe em art_src (a guarda, ou o fim
do golpe no ar) para ENCAIXAR no combo: o golpe novo começa na pose em que o
anterior termina. Os quadros brutos ficam em
tools/art/pixellab_raw/combo_moves/<golpe>[_<take>]/NN.png (o 00 é a entrada).
Depois: tools/art/import_combo_moves.py escolhe os quadros e monta a folha.

Custo: 1 a 2 gerações por golpe de 8 quadros, mais nos de 16 (POST /v2/animate-pixminimax).
O token é posto pelo proxy do ambiente (não há chave aqui).
"""
from __future__ import annotations

import base64
import json
import sys
import time
import urllib.request
from pathlib import Path

from common import ROOT

API = "https://api.pixellab.ai/v2"
SOURCE = ROOT / "art_src" / "heroes" / "wanderer"
RAW = ROOT / "tools" / "art" / "pixellab_raw" / "combo_moves"
SUBJECT = "a grey-haired swordsman in dark plate armour with a long blue cape and a red scarf, holding a longsword"
FACING = " He keeps facing right in strict side profile the whole time. The sword keeps the same length."
GUARD = "standing in a low guard stance, sword held forward and low"
AIRBORNE = "in mid-air with knees tucked, sword held out in front"
#: golpe -> (quadro inicial, quadro final ou None, pose inicial, movimento, quadros)
MOVES: dict[str, tuple[str, str | None, str, str, int]] = {
    "heavy_thrust": ("idle/00", "idle/00", GUARD,
        "He pulls the sword back to his hip with both hands, then lunges forward on his front leg with a long, straight, "
        "powerful thrust, the sword arm fully extended horizontally. He holds the thrust for a moment, then steps back "
        "into his guard stance.", 8),
    "launcher": ("idle/00", "idle/00", GUARD,
        "He drops into a deep crouch with the sword tip near the ground behind him, then swings the sword upward in a "
        "big rising uppercut arc in front of him, ending with the blade raised high above his head, body stretched "
        "up on his toes. Then he lowers the sword back into his guard stance. His feet stay on the ground.", 8),
    "heavy_slam": ("idle/00", "idle/00", GUARD,
        "He raises the sword high above his head with both hands, then smashes it straight down onto the ground in "
        "front of him, bending his knees deeply with the impact, the blade hitting the floor. Then he pulls the sword "
        "up and returns to his guard stance.", 8),
    "air_2": ("attack_air/07", None, AIRBORNE,
        "Floating in mid-air, he swings the sword in a fast horizontal backhand slash at chest height, from behind his "
        "back to the front, torso twisting with the cut, knees tucked. He stays in the air at the same height.", 8),
    "air_3": ("air_2/last", None, AIRBORNE,
        "Floating in mid-air, he twists his whole body and slashes diagonally upward, from low in front to high above "
        "his head, finishing with the blade raised high. He stays in the air at the same height.", 8),
    "air_hammer": ("attack_air/07", None, AIRBORNE,
        "In mid-air he lifts the sword high above his head with both hands, arching his back, then chops straight "
        "down with all his weight, the blade ending pointed down and forward below his feet, cape flying up.", 8),
    "air_rise": ("attack_air/07", None, AIRBORNE,
        "In mid-air he swings the sword upward in a rising uppercut arc, from low in front to straight above his "
        "head, his body stretching upward with the cut, ending with the sword raised overhead.", 8),
    "run_heavy": ("attack_run/00", "idle/00", "sprinting forward, leaning low, sword held back behind him",
        "He dashes forward low with the sword dragged behind him, then swings a wide horizontal sweeping slash across "
        "his whole body from back to front, sliding to a stop on his front foot. Then he straightens up into his "
        "guard stance.", 8),
    # --- Peças de combo (A Contrafogo, S Passo de Cinza, D Sete Covas) ---
    # 16 quadros cada: o Italo achou a 1ª leva (8 quadros, 3 por corte) com cara de
    # "slides". Mais desenhos intermediários e um golpe emendando no outro.
    # A · Contrafogo: lança a lâmina como quem lança um gancho na corrente e
    # arranca de volta com o corpo todo (o gesto tem de LER como puxar).
    "backdraft": ("idle/00", "idle/00", GUARD,
        "He winds up, swinging the sword back over his rear shoulder, then casts it forward in one big overhand "
        "whip-crack as if throwing a hooked chain far ahead, front foot stepping in, sword arm fully extended forward "
        "at chest height. He holds the reach for a beat. Then he grabs the hilt with both hands, sinks his weight onto "
        "his back leg and yanks the sword hard back to his rear shoulder, leaning his whole body far backward with his "
        "front foot lifting off the ground, as if hauling in a heavy rope, cape and scarf snapping forward. Finally he "
        "drops back into his guard stance. Smooth, continuous motion.", 16),
    "backdraft_air": ("attack_air/07", None, AIRBORNE,
        "Floating in mid-air with knees tucked, he winds up, swinging the sword back over his rear shoulder, then "
        "casts it forward in one big overhand whip-crack as if throwing a hooked chain far ahead, sword arm fully "
        "extended forward. He holds the reach for a beat. Then he grabs the hilt with both hands and yanks the sword "
        "hard back to his rear shoulder, leaning his whole body far backward, legs kicking forward, as if hauling in "
        "a heavy rope, cape and scarf snapping forward. He stays in the air at the same height. Smooth, continuous "
        "motion.", 16),
    # S · Passo de Cinza: reaparece agachado, lâmina no quadril, e rasga para cima.
    "ash_step": ("skill_sheath/00", "idle/00", "crouching low with the sword held back at his rear hip, blade pointing behind him",
        "From the deep crouch he uncoils and explodes upward, twisting his torso, and rips the sword in one long, "
        "unbroken backhand rising arc from his rear hip, low across the ground in front of him and up to high above "
        "his head, leaving the ground in a small leap with his front knee raised. He hangs at the top for a moment "
        "with the blade overhead, cape and scarf trailing behind the motion, then lands softly with bent knees and "
        "settles into his guard stance. Smooth, flowing, continuous motion with follow-through.", 16),
    "ash_step_air": ("attack_air/07", None, AIRBORNE,
        "In mid-air he curls tight with the sword pulled back at his rear hip, then uncoils and rips the sword in one "
        "long, unbroken backhand rising arc from low behind him, under his feet and up to high above his head, his "
        "body stretching upward with one knee raised. He hangs stretched out for a moment with the blade overhead, "
        "cape and scarf trailing behind the motion. Smooth, flowing, continuous motion with follow-through.", 16),
    # D · Sete Covas: um oito contínuo (desce e sobe) que volta à pose do começo:
    # a 1ª metade vira os cortes pares, a 2ª os ímpares, e um emenda no outro.
    "graves_cuts": ("graves_cuts/02", "graves_cuts/02", "standing with feet wide, sword raised high above his rear shoulder",
        "A flowing figure-eight flurry without any pause: he slashes the sword diagonally down from above his rear "
        "shoulder to low in front of him, torso twisting and front knee bending with the cut, then immediately flows "
        "into a backhand rising slash from low in front back up to above his rear shoulder, straightening up, ending "
        "in exactly the starting pose. Cape and scarf whip behind each cut. Smooth, continuous motion.", 16),
    "graves_cuts_air": ("attack_air/07", "attack_air/07", AIRBORNE,
        "In mid-air with knees tucked, a flowing figure-eight flurry without any pause: he whips the sword up and "
        "slashes diagonally down in front of him, torso twisting with the cut, then immediately flows into a backhand "
        "rising slash from low in front back up, ending in exactly the starting pose. Cape and scarf whip behind each "
        "cut. He stays in the air at the same height. Smooth, continuous motion.", 16),
    "graves_end": ("idle/00", "skill_plunge/03", GUARD,
        "He flips the sword so the blade points straight down and raises it high above his head with both hands, "
        "rising onto his toes, holds it there for a beat, then drops onto one knee with his whole weight and drives "
        "the blade straight down into the ground in front of him, holding the hilt with both hands, head bowed, "
        "cape and scarf flying up and then settling slowly. Smooth, continuous motion with follow-through.", 16),
    # --- Golpes que ainda usavam animação emprestada (16 quadros, regra de fluidez) ---
    # Giro (Z Z → Forte): ele vira de costas no meio; por isso não leva o FACING.
    "heavy_spin": ("idle/00", "idle/00", GUARD,
        "He coils, twisting his torso back with the sword drawn behind his rear hip, then whirls one full 360-degree "
        "spin on his front foot, the sword sweeping all the way around him at chest height in one big horizontal "
        "circle, cape and scarf whirling around his body. He comes out of the turn with a second, wider horizontal "
        "slash forward with full follow-through, then settles back into his guard stance. He starts and ends facing "
        "right in side profile. The sword keeps the same length. Smooth, continuous motion.", 16),
    # Corte que sobe (↑ + Forte): sai do chão com a lâmina e acaba na pose do ar,
    # para o Z no ar emendar.
    "heavy_rise": ("idle/00", "attack_air/07", GUARD,
        "He drops low with the sword tip sweeping down behind him, then springs straight up off the ground, ripping "
        "the sword upward in one long rising uppercut arc from the ground in front of him to high above his head, "
        "body stretched and spiralling upward, cape and scarf trailing below him. At the top he tucks his knees and "
        "brings the sword out in front of him, floating in mid-air. Smooth, continuous motion with follow-through.", 16),
    # Estaca (↓ + Forte no ar): a 1ª parte é o preparo no ar, a 2ª é o pouso
    # (a queda no meio usa a pose attack_down_air que já existe).
    "air_stake": ("attack_air/07", "idle/00", AIRBORNE,
        "In mid-air he flips the sword so the blade points straight down, gripping the hilt with both hands, and "
        "raises it high above his head with his back arched. Then he drops straight down and lands hard on one knee, "
        "driving the blade vertically into the ground in front of him, head bowed, cape and scarf flying up. He holds "
        "for a beat, then wrenches the sword out of the ground and rises into his guard stance. Smooth, continuous "
        "motion.", 16),
    # 1º corte no ar (Z no ar): começa e acaba na pose do ar, então emenda no
    # 2º corte e em si mesmo depois do salto no ar.
    "air_1": ("attack_air/07", "attack_air/07", AIRBORNE,
        "Floating in mid-air with knees tucked, he twists his shoulders back, drawing the sword behind his rear "
        "shoulder, then whips it in one fast forehand horizontal slash across to the front at chest height, torso "
        "uncoiling with the cut, cape and scarf snapping. He follows through past his front side and brings the sword "
        "back out in front of him, ending in exactly the starting pose. He stays in the air at the same height. "
        "Smooth, continuous motion.", 16),
}
#: Golpes em que ele gira o corpo: não levam a frase de "sempre de perfil".
TURNS = ("heavy_spin",)
#: Golpes que só saem quando pedidos pelo nome (não entram no "gerar tudo").
ON_REQUEST = ("air_3", "backdraft", "backdraft_air", "ash_step", "ash_step_air", "graves_cuts", "graves_cuts_air",
    "graves_end", "heavy_spin", "heavy_rise", "air_stake", "air_1")


def _image(path: Path) -> dict:
    return {"type": "base64", "base64": base64.b64encode(path.read_bytes()).decode(), "format": "png"}


def _call(method: str, path: str, body: dict | None = None) -> dict:
    request = urllib.request.Request(API + path, method=method,
        data=json.dumps(body).encode() if body is not None else None,
        headers={"Authorization": "Bearer dummy", "Content-Type": "application/json", "User-Agent": "art-tools"})
    with urllib.request.urlopen(request, timeout=120) as reply:
        return json.loads(reply.read())


def _frame(reference: str, take: str) -> Path:
    name, index = reference.split("/")
    if (SOURCE / name).is_dir() and index != "last":
        return SOURCE / name / f"{index}.png"
    folder = RAW / (f"{name}_{take}" if take and (RAW / f"{name}_{take}").is_dir() else name)
    frames = sorted(folder.glob("*.png"))
    return frames[-1] if index == "last" else folder / f"{index}.png"


def submit(name: str, take: str) -> str:
    first, last, pose, motion, count = MOVES[name]
    body = {
        "first_frame": _image(_frame(first, take)), "description": motion + ("" if name in TURNS else FACING),
        "frame_count": count,
        "direction": "east", "view": "side", "subject_description": SUBJECT, "initial_pose": pose,
        "no_background": True,
    }
    if last is not None:
        body["last_frame"] = _image(_frame(last, take))
    return _call("POST", "/animate-pixminimax", body)["background_job_id"]


def collect(name: str, take: str, job: str) -> bool:
    status = _call("GET", f"/background-jobs/{job}")
    if status.get("status") in ("processing", "queued", "pending"):
        return False
    if status.get("status") != "completed":
        print(f"{name}: falhou: {json.dumps(status)[:400]}")
        return True
    folder = RAW / (f"{name}_{take}" if take else name)
    folder.mkdir(parents=True, exist_ok=True)
    for index, image in enumerate(status["last_response"]["images"]):
        (folder / f"{index:02d}.png").write_bytes(base64.b64decode(image["base64"]))
    print(f"{name}: {len(status['last_response']['images'])} quadros em {folder}")
    return True


def main(names: list[str], take: str) -> None:
    jobs = {}
    for name in names:
        jobs[name] = submit(name, take)
        print(f"{name}: pedido {jobs[name]}")
    while jobs:
        time.sleep(8)
        for name in list(jobs):
            if collect(name, take, jobs[name]):
                del jobs[name]


if __name__ == "__main__":
    arguments = sys.argv[1:]
    chosen_take = ""
    if "--take" in arguments:
        at = arguments.index("--take")
        chosen_take = arguments[at + 1]
        del arguments[at:at + 2]
    main(arguments or [name for name in MOVES if name not in ON_REQUEST], chosen_take)
