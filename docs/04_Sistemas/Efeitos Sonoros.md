---
tags: [blightborn, sistemas]
status: em-progresso
---
# Efeitos Sonoros

Todos os sons do jogo são gerados com o **Stable Audio Open 1.0** (Stability AI, licença Community: grátis até US$ 1 mi/ano de receita) na GPU do PC do Italo.

## Como tocam
- Autoload `Sfx` (`src/audio/sfx.gd`): cada som tem 3 a 8 versões; a cada toque sorteia uma diferente da última e varia a altura em ±8%.
- `SfxManifest` (`src/audio/sfx_manifest.gd`) lista os arquivos; é gerado, não editar à mão.
- Nomes antigos (`hurt`, `growl`, `enemy_swing`...) seguem valendo por `Sfx.ALIASES`; nome sem arquivo cai no som sintetizado (`SoundSynth`).
- Inimigos: `EnemySounds` escolhe o som pela animação e pela voz do inimigo (`Enemy.voice`: husk, watcher, digger, colossus, mother, raider). Vale para o inimigo do servidor/offline e para o boneco do cliente online.
- Passo: `Sfx.ground` (terra ou pedra) vem do chão da sala (`RoomLayout.floor`).
- Fundo: Refúgio, ar livre (`open_sky`) e lugar fechado têm loops próprios (`Sfx.set_ambience`).

## Como gerar mais
1. Prompts em `art_src/audio/sons.json` (id, prompt, negativo, segundos, variações).
2. No PC: `B:\IA - Tatas\StableAudio\gerar_sfx.py` (venv próprio, torch cu128 para a RTX 5070) gera os brutos; viram FLAC em `art_src/audio/brutos/<id>/<n>.flac`.
3. `python tools/audio/montar_sfx.py`: trata (passa-alta, corte de silêncio e cauda, só a primeira batida em passos, volume igual por RMS, loops em OGG) e reescreve o manifesto.
4. Versão ruim: pôr o número em `DESCARTAR` no `montar_sfx.py` e rodar de novo.

## Decisões
- Sem som de lâmina batendo no chão (Italo, 2026-12-08): o mergulho toca só a queda.
- Voz humana (gemido, grito) fica de fora: o modelo é fraco nisso.
- 14ª leva (2026-12-19): `chain_cast`, `chain_yank`, `ash_vanish`, `ash_rise`, `super_flash` no jogo como provisórios e `super_inhale` como alternativa, à espera da escolha do Italo; tabela em [[Habilidades no Combo]]. Pedido de som "macio" ("soft airy puff") leva o modelo a quase silêncio: duas das oito versões do `ash_vanish` saíram mudas e estão em `DESCARTAR`.
- Não gerar sons no PC enquanto o Italo joga: a geração divide a placa de vídeo, derruba o FPS dele e fica dezenas de vezes mais lenta. Perguntar antes e rodar uma geração só.

## Ainda sem uso
`stoke`, `fire_loop`, `pickup_ash`, `gate_close`, `husk_pounce`, `husk_hurt`.
