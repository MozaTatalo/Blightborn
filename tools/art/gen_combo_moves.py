"""Gera no PixelLab as animações próprias dos golpes fortes e do combo aéreo do Aurélio.

    python tools/art/gen_combo_moves.py [golpe ...] [--take b]

Cada golpe parte de um quadro que já existe em art_src (a guarda, ou o fim
do golpe no ar) para ENCAIXAR no combo: o golpe novo começa na pose em que o
anterior termina. Os quadros brutos ficam em
tools/art/pixellab_raw/combo_moves/<golpe>[_<take>]/NN.png (o 00 é a entrada).
Depois: tools/art/import_combo_moves.py escolhe os quadros e monta a folha.

Custo: 1 a 2 gerações por golpe (POST /v2/animate-pixminimax, 8 quadros).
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
    # A · Contrafogo: corte largo que solta a meia-lua e o puxão de volta.
    "backdraft": ("idle/00", "idle/00", GUARD,
        "He whips the sword in one wide, flat horizontal slash at chest height, ending with the sword arm fully "
        "extended forward. Then he plants his feet wide, grips the hilt with both hands and hauls the sword back hard "
        "toward his rear hip, leaning his whole body backward as if pulling a heavy rope, cape snapping forward. "
        "He ends in his guard stance.", 8),
    "backdraft_air": ("attack_air/07", None, AIRBORNE,
        "Floating in mid-air with knees tucked, he whips the sword in one wide, flat horizontal slash at chest height, "
        "ending with the sword arm fully extended forward. Then he grips the hilt with both hands and hauls the sword "
        "back hard toward his rear shoulder, leaning backward as if pulling a heavy rope. He stays in the air at the "
        "same height.", 8),
    # S · Passo de Cinza: reaparece agachado, lâmina no quadril, e rasga para cima.
    "ash_step": ("skill_sheath/00", "idle/00", "crouching low with the sword held back at his rear hip, blade pointing behind him",
        "From the deep crouch he explodes upward, twisting his torso, and rips the sword in a backhand rising slash "
        "from his rear hip up across his body to high above his front shoulder, leaving the ground in a small leap "
        "with his front knee raised, cape and scarf whipping around him. Then he lands and settles into his guard "
        "stance.", 8),
    "ash_step_air": ("attack_air/07", None, AIRBORNE,
        "In mid-air he curls tight with the sword pulled back at his rear hip, then uncoils and rips the sword in a "
        "backhand rising slash from low behind him to high above his front shoulder, his body stretching upward with "
        "one knee raised, cape and scarf whipping around him.", 8),
    # D · Sete Covas: dois cortes secos (o clipe vira os cortes pares e ímpares) e a cravada.
    "graves_cuts": ("idle/00", None, GUARD,
        "Without moving his feet he delivers two lightning-fast cuts: first a tight diagonal slash from above his "
        "right shoulder down to low in front of him, then immediately a tight diagonal backhand slash from low in "
        "front back up to above his shoulder. His torso twists sharply with each cut, feet planted wide.", 8),
    "graves_cuts_air": ("attack_air/07", None, AIRBORNE,
        "In mid-air with knees tucked he slashes the sword diagonally downward in front of him, then immediately "
        "slashes it diagonally back upward in front of him: two quick cuts, each leaving a white motion trail. "
        "He keeps his knees tucked and stays in the air at the same height.", 8),
    "graves_end": ("idle/00", "skill_plunge/03", GUARD,
        "He flips the sword so the blade points straight down, raises it high above his head with both hands, then "
        "drops onto one knee and drives the blade straight down into the ground in front of him, holding the hilt "
        "with both hands, head bowed, cape settling.", 8),
}
#: Golpes que só saem quando pedidos pelo nome (não entram no "gerar tudo").
ON_REQUEST = ("air_3", "backdraft", "backdraft_air", "ash_step", "ash_step_air", "graves_cuts", "graves_cuts_air",
    "graves_end")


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
        "first_frame": _image(_frame(first, take)), "description": motion + FACING, "frame_count": count,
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
