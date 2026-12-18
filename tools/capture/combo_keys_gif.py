"""Monta o GIF de uma rota de combo com as teclas na tela.

Entrada: a pasta de quadros e o arquivo de teclas que tools/tests/combo_routes.gd
grava (--shots=PASTA --keys=ARQUIVO). Embaixo do jogo vai uma faixa com todas
as teclas da rota, na ordem; a tecla acende no quadro em que foi apertada.

Uso: python tools/capture/combo_keys_gif.py PASTA teclas.json saida.gif [--fps 20]
(os quadros são 1 a cada 2 passos do jogo: 30 por segundo = velocidade real).
"""
import argparse
import json
import subprocess
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
CROP = (60, 0, 1020, 624)  # jogo: barras e contador de combo à esquerda, ação no meio
OUT_WIDTH = 720
STRIP = 132
LABELS = {"attack": "Z", "heavy": "X", "jump": "↑"}
NAMES = {"attack": "fraco", "heavy": "FORTE", "jump": "pulo"}
LIT_FRAMES = 12  # passos do jogo que a tecla fica acesa
WAIT_GAP = 20    # espera entre teclas (passos) acima disto ganha um aviso


def cap_text(key: dict) -> str:
    label = LABELS.get(key["key"], key["key"])
    return "↑+" + label if key.get("with") == "move_up" else label


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("shots")
    parser.add_argument("keys")
    parser.add_argument("out")
    parser.add_argument("--fps", type=int, default=20)
    parser.add_argument("--tail", type=int, default=70, help="passos do jogo depois da última tecla")
    args = parser.parse_args()

    keys = json.loads(Path(args.keys).read_text())
    shots = sorted(Path(args.shots).glob("*.png"))
    first = keys[0]["frame"] - 24
    last = keys[-1]["frame"] + args.tail
    shots = [s for s in shots if first <= int(s.stem) <= last]
    scale = OUT_WIDTH / (CROP[2] - CROP[0])
    game_h = round((CROP[3] - CROP[1]) * scale)
    big = ImageFont.truetype(FONT, 24)
    small = ImageFont.truetype(FONT, 12)
    title = ImageFont.truetype(FONT, 14)

    # Onde cada tecla fica na faixa (uma espera longa abre um vão com aviso).
    slots = []
    x = 14.0
    for index, key in enumerate(keys):
        wide = 66 if key.get("with") else 40
        gap = keys[index]["frame"] - keys[index - 1]["frame"] if index else 0
        if gap > WAIT_GAP:
            x += 26
        slots.append((x, wide, gap))
        x += wide + 8
    shrink = min(1.0, (OUT_WIDTH - 14) / x)

    work = Path(tempfile.mkdtemp())
    for count, shot in enumerate(shots):
        frame = int(shot.stem)
        game = Image.open(shot).convert("RGB").crop(CROP).resize((OUT_WIDTH, game_h), Image.NEAREST)
        canvas = Image.new("RGB", (OUT_WIDTH, game_h + STRIP), (14, 12, 16))
        canvas.paste(game, (0, 0))
        draw = ImageDraw.Draw(canvas)
        current = -1
        for index, key in enumerate(keys):
            if frame >= key["frame"]:
                current = index
        seconds = max(frame - keys[0]["frame"], 0) / 60.0
        draw.text((14, game_h + 8), "TECLAS, na ordem (acende na hora do aperto) · vídeo a 67% da velocidade", font=title, fill=(170, 160, 150))
        draw.text((OUT_WIDTH - 14, game_h + 8), "%.2f s" % seconds, font=title, fill=(170, 160, 150), anchor="ra")
        top = game_h + 36
        for index, key in enumerate(keys):
            left, wide, gap = slots[index]
            left *= shrink
            wide *= shrink
            lit = index == current and frame - key["frame"] < LIT_FRAMES
            done = index <= current
            heavy = key["key"] == "heavy"
            if lit:
                fill, edge, ink = ((255, 150, 40) if heavy else (255, 226, 120)), (255, 255, 255), (20, 14, 10)
            elif done:
                fill, edge, ink = (52, 60, 52), (96, 130, 96), (150, 190, 150)
            else:
                fill, edge, ink = (30, 28, 34), ((190, 110, 50) if heavy else (120, 116, 126)), (225, 220, 215)
            grow = 4 if lit else 0
            draw.rounded_rectangle((left - grow, top - grow, left + wide + grow, top + 44 + grow), 7, fill=fill, outline=edge, width=2)
            draw.text((left + wide / 2, top + 22), cap_text(key), font=big, fill=ink, anchor="mm")
            draw.text((left + wide / 2, top + 58), NAMES.get(key["key"], ""), font=small, fill=(140, 132, 126) if not lit else (255, 235, 190), anchor="mm")
            if gap > WAIT_GAP:
                draw.text((left - 16 * shrink, top + 22), "…", font=big, fill=(120, 150, 190), anchor="mm")
        if current >= 0 and current + 1 < len(keys):
            gap = keys[current + 1]["frame"] - keys[current]["frame"]
            note = "próxima tecla em %.2f s" % (gap / 60.0)
            if gap > WAIT_GAP:
                note += "  (espera: " + ("ele sobe até a Carcaça" if keys[current]["key"] == "jump" else "ele pousa") + ")"
            draw.text((14, game_h + STRIP - 20), note, font=title, fill=(120, 150, 190))
        canvas.save(work / ("%04d.png" % count))
    palette = work / "palette.png"
    pattern = str(work / "%04d.png")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", str(args.fps), "-i", pattern,
        "-vf", "palettegen=max_colors=160:stats_mode=diff", str(palette)], check=True)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", str(args.fps), "-i", pattern, "-i", str(palette),
        "-lavfi", "paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle", "-loop", "0", args.out], check=True)
    print("%s: %d quadros, %.1f MB" % (args.out, len(shots), Path(args.out).stat().st_size / 1e6))


if __name__ == "__main__":
    main()
