#!/usr/bin/env python3
"""Traz um efeito do PixelLab VFX (POST /v2/vfx) para o jogo.

Uso:
    python tools/art/import_vfx.py <pasta_do_resultado> <id> [--ramp fire|blood|rot|bone|spark] [--loop] [--from blood] [--skip N]

--from <rampa> recolore: prende na rampa de origem e troca tom por tom
pela rampa --ramp (ex.: o respingo vermelho vira o sangue podre da praga).
--skip N joga fora os N primeiros quadros (ex.: um clarão redondo que destoa).

<pasta_do_resultado> tem o <nome>.png (folha em grade) e o <nome>.json que o
PixelLab entrega. Sai assets/vfx/px/<id>.png (uma tira horizontal, um quadro
ao lado do outro) e assets/vfx/px/<id>.json:

    {"frame": [w, h], "count": n, "durations": [ms...], "anchor": [x, y], "loop": bool}

anchor é o ponto da folha que fica em cima de onde o efeito nasce (os pés de
quem solta, ou o ponto do acerto). O SheetFx (src/vfx/sheet_fx.gd) toca isso.

--ramp prende as cores a uma rampa da paleta do jogo (ver docs/04_Sistemas/
Padrao de Efeitos.md): cada pixel vai para o tom da rampa de luminância mais
próxima, mantendo o alfa. É o que segura o traço igual entre efeitos.
"""
import json
import os
import sys

from PIL import Image

RAMPS = {
    # do mais escuro ao mais claro
    "fire": ["3a0804", "8c140a", "c8380e", "ff731a", "ffb347", "ffe073", "fff6d8"],
    "blood": ["1e0203", "2e0405", "4a0708", "6b0a0d", "8a1013", "a3171a"],
    # sangue podre da praga (Enemy.blood_color padrão = #333d14)
    "rot": ["0d1004", "161b06", "232a0c", "333d14", "4a5a1c", "5f7226"],
    "bone": ["2b2620", "4a4236", "6b604c", "9c9076", "c2b693", "dbd1ad", "8c9e52", "5d6b33"],
    "spark": ["7a3410", "c8580e", "ff9a3c", "ffdc8c", "fff6d8"],
    # terra de cova (pá do Coveiro): marrons apagados, pedrisco claro no topo
    "earth": ["1a120c", "2e2016", "45301f", "5e432b", "7a5a3a", "9a7a55", "8a8478"],
    # corda de cânhamo (laço e forca do Carrasco): mesmos tons da corda do jogo
    "rope": ["1b130e", "45301e", "735c43", "9a7a55", "bc8944"],
    # pedra do chão (lascas da machadada)
    "stone": ["1c1b1f", "34323a", "4f4c55", "6e6a72", "8f8a8e", "b0aaa6"],
    # roxo dos olhos do Carrasco (a virada de fase)
    "violet": ["1a0a1f", "3a1440", "5e2269", "8a3a99", "b45fc7", "e0a8ef"],
}


def hex_rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def lum(c):
    return 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]


def recolor(img, ramp, source):
    """Troca cada tom da rampa [source] pelo tom de mesma posição em [ramp]."""
    img = snap(img, source)
    src = [hex_rgb(h) for h in RAMPS[source]]
    dst = [hex_rgb(h) for h in RAMPS[ramp]]
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            c = px[x, y]
            if c[3] and c[:3] in src:
                i = round(src.index(c[:3]) * (len(dst) - 1) / (len(src) - 1))
                px[x, y] = dst[i] + (255,)
    return img


def snap(img, ramp):
    colors = [hex_rgb(h) for h in RAMPS[ramp]]
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            best = min(colors, key=lambda c: (c[0] - r) ** 2 * 3 + (c[1] - g) ** 2 * 4 + (c[2] - b) ** 2 * 2)
            # alfa duro: pixel art não tem meio-transparente
            px[x, y] = best + ((255 if a >= 96 else 0),)
    return img


def main():
    args = sys.argv[1:]
    ramp = None
    source = None
    if "--from" in args:
        i = args.index("--from")
        source = args[i + 1]
        del args[i:i + 2]
    skip = 0
    if "--skip" in args:
        i = args.index("--skip")
        skip = int(args[i + 1])
        del args[i:i + 2]
    loop = "--loop" in args
    if loop:
        args.remove("--loop")
    if "--ramp" in args:
        i = args.index("--ramp")
        ramp = args[i + 1]
        del args[i:i + 2]
    src, fx_id = args
    pngs = [f for f in os.listdir(src) if f.endswith(".png") and not f.endswith("-normals.png")]
    base = os.path.join(src, pngs[0][:-4])
    sheet = Image.open(base + ".png").convert("RGBA")
    meta = json.load(open(base + ".json"))
    frames = meta["frames"]
    if isinstance(frames, dict):
        frames = list(frames.values())
    frames = frames[skip:]
    w, h = frames[0]["frame"]["w"], frames[0]["frame"]["h"]
    strip = Image.new("RGBA", (w * len(frames), h))
    for i, f in enumerate(frames):
        r = f["frame"]
        strip.paste(sheet.crop((r["x"], r["y"], r["x"] + r["w"], r["y"] + r["h"])), (i * w, 0))
    if ramp and source:
        strip = recolor(strip, ramp, source)
    elif ramp:
        strip = snap(strip, ramp)
    anchor = (meta.get("meta") or {}).get("anchor")
    if anchor and "x" in anchor:
        ax, ay = anchor["x"], anchor["y"]
    else:
        p = frames[0].get("pivot", {"x": 0.5, "y": 0.5})
        ax, ay = round(p["x"] * w), round(p["y"] * h)
    out_dir = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "vfx", "px")
    os.makedirs(out_dir, exist_ok=True)
    strip.save(os.path.join(out_dir, fx_id + ".png"))
    info = {
        "frame": [w, h],
        "count": len(frames),
        "durations": [f.get("duration", 80) for f in frames],
        "anchor": [ax, ay],
        "loop": loop,
    }
    json.dump(info, open(os.path.join(out_dir, fx_id + ".json"), "w"))
    print(fx_id, info["frame"], info["count"], "anchor", info["anchor"], "ramp", ramp)


if __name__ == "__main__":
    main()
