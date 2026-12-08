"""Gera efeitos sonoros com Stable Audio Open 1.0.

Uso:
  .venv\\Scripts\\python.exe gerar_sfx.py amostras.json            # gera tudo
  .venv\\Scripts\\python.exe gerar_sfx.py amostras.json swing hit  # só esses ids

JSON: lista de {id, prompt, negative?, seconds, variations?, seed?}
Saída: saida/<id>/<id>_<n>.wav (tratado) e saida/<id>/bruto_<n>.wav (sem tratamento)
Tratado = mono 44,1 kHz 16-bit, início cortado (-40 dB), cauda cortada (-45 dB),
fade-out curto, pico normalizado a -1 dBFS.
"""
import os, sys, json, time, pathlib

BASE = pathlib.Path(__file__).resolve().parent
# Só o cache de modelos vai para o B:. Usei HF_HUB_CACHE em vez de HF_HOME: o token do
# `hf auth login` continua em %USERPROFILE%\.cache\huggingface\token e é encontrado.
os.environ.setdefault("HF_HUB_CACHE", str(BASE / "hf_cache" / "hub"))
# Se o login foi feito com HF_HOME apontando para hf_cache, o token está lá.
_tok_b = BASE / "hf_cache" / "token"
_tok_padrao = pathlib.Path.home() / ".cache" / "huggingface" / "token"
if "HF_TOKEN_PATH" not in os.environ and "HF_HOME" not in os.environ \
        and _tok_b.exists() and not _tok_padrao.exists():
    os.environ["HF_TOKEN_PATH"] = str(_tok_b)

import numpy as np
import soundfile as sf
import torch
from diffusers import StableAudioPipeline

PASSOS = 100
GUIDANCE = 7.0
SEED_BASE = 1000
SR_SAIDA = 44100
NEG_PADRAO = "music, melody, speech, talking, voice, singing, low quality, distortion, static noise"


def db(x):
    return 10 ** (x / 20)


def tratar(audio_mono):
    a = audio_mono.astype(np.float32)
    pico = np.abs(a).max()
    if pico <= 0:
        return a
    env = np.abs(a) / pico
    # início: primeira amostra acima de -40 dB (com 5 ms de folga)
    acima = np.where(env > db(-40))[0]
    ini = max(acima[0] - int(0.005 * SR_SAIDA), 0)
    # cauda: RMS em janelas de 20 ms; corta depois da última janela acima de
    # -50 dB do RMS máximo. Duração mínima 0,35 s (se o bruto tiver isso).
    jan = int(0.02 * SR_SAIDA)
    nj = len(a) // jan
    rms = np.sqrt(np.mean(a[: nj * jan].reshape(nj, jan) ** 2, axis=1))
    vivas = np.where(rms > rms.max() * db(-50))[0]
    fim = (vivas[-1] + 1) * jan if len(vivas) else len(a)
    fim = max(fim, ini + int(0.35 * SR_SAIDA))
    fim = min(fim, len(a))
    a = a[ini:fim].copy()
    # fade-out curto (40 ms)
    n = min(int(0.04 * SR_SAIDA), len(a))
    a[-n:] *= np.linspace(1, 0, n, dtype=np.float32)
    # normaliza pico a -1 dBFS
    a = a / np.abs(a).max() * db(-1)
    return a


def para_mono_44k(audio_tensor, sr):
    a = audio_tensor.float().cpu()  # (canais, amostras)
    a = a.mean(dim=0, keepdim=True)
    if sr != SR_SAIDA:
        import torchaudio.functional as F
        a = F.resample(a, sr, SR_SAIDA)
    return a[0].numpy()


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    args = sys.argv[1:]
    retratar = "--retratar" in args
    args = [a for a in args if a != "--retratar"]
    itens = json.loads(pathlib.Path(args[0]).read_text(encoding="utf-8-sig"))
    if len(args) > 1:
        itens = [i for i in itens if i["id"] in args[1:]]

    saida = BASE / "saida"
    rel_path = saida / "relatorio.json"
    anterior = {}
    if rel_path.exists():
        anterior = {r["id"]: r for r in json.loads(rel_path.read_text(encoding="utf-8-sig"))}

    if retratar:  # refaz só o tratamento a partir dos bruto_N.wav, sem gerar
        for item in itens:
            pasta = saida / item["id"]
            for bruto in sorted(pasta.glob("bruto_*.wav")):
                n = bruto.stem.split("_")[1]
                a, srb = sf.read(bruto, dtype="float32")
                sf.write(pasta / f"{item['id']}_{n}.wav", tratar(a), srb, subtype="PCM_16")
            print(f"{item['id']}: retratado")
        return

    t0 = time.time()
    pipe = StableAudioPipeline.from_pretrained(
        "stabilityai/stable-audio-open-1.0", torch_dtype=torch.float16
    ).to("cuda")
    sr = pipe.vae.sampling_rate
    print(f"Modelo carregado em {time.time() - t0:.1f}s (sr nativo {sr})")

    for item in itens:
        sid = item["id"]
        pasta = saida / sid
        pasta.mkdir(parents=True, exist_ok=True)
        nvar = int(item.get("variations", 4))
        seed0 = int(item.get("seed", SEED_BASE))
        torch.cuda.reset_peak_memory_stats()
        t = time.time()
        arquivos = []
        for n in range(1, nvar + 1):
            seed = seed0 + n
            audio = pipe(
                item["prompt"],
                negative_prompt=item.get("negative", NEG_PADRAO),
                num_inference_steps=PASSOS,
                guidance_scale=GUIDANCE,
                audio_end_in_s=float(item["seconds"]),
                num_waveforms_per_prompt=1,
                generator=torch.Generator("cuda").manual_seed(seed),
            ).audios[0]
            mono = para_mono_44k(audio, sr)
            bruto = pasta / f"bruto_{n}.wav"
            final = pasta / f"{sid}_{n}.wav"
            sf.write(bruto, mono, SR_SAIDA, subtype="PCM_16")
            sf.write(final, tratar(mono), SR_SAIDA, subtype="PCM_16")
            arquivos.append({"seed": seed, "wav": str(final), "bruto": str(bruto)})
        dt = time.time() - t
        vram = torch.cuda.max_memory_allocated() / 2**30
        print(f"{sid}: {nvar} variações em {dt:.1f}s ({dt / nvar:.1f}s cada), pico VRAM {vram:.2f} GB")
        anterior[sid] = {"id": sid, "prompt": item["prompt"], "segundos_total": round(dt, 1),
                         "segundos_por_variacao": round(dt / nvar, 1),
                         "vram_pico_gb": round(vram, 2), "arquivos": arquivos}
        # salva a cada som, para não perder o relatório se cair no meio
        rel_path.write_text(json.dumps(list(anterior.values()), indent=2, ensure_ascii=False), encoding="utf-8")
    print("Pronto:", saida)


if __name__ == "__main__":
    main()
