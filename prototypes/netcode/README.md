# Protótipo de rede (etapa 0)

Projeto Godot separado do jogo. Serve para sentir e medir a arquitetura de `docs/04_Sistemas/Arquitetura Online.md` antes de mexer no jogo de verdade: servidor que manda em tudo, herói previsto e corrigido no cliente, compensação de atraso da esquiva e uma sala com 50 heróis.

## Como rodar

- **Abrir e jogar:** `Blightborn-ProtoRede.exe`. Sobe um servidor escondido e conecta nele.
- **Só o servidor (como num VPS):** `godot --headless -- --server --bots=49`
- **Cliente num servidor de fora:** `--connect=ENDERECO`
- **Teste automático:** `godot --headless -- --selftest --rtt=100 --bots=0 --seconds=60` (acrescente `--nocomp` ou `--nopredict` para comparar)

## Teclas

| Tecla | O que faz |
|---|---|
| Setas, Espaço, Z, X | Andar, pular, atacar, esquivar |
| F1 / F2 | Menos / mais atraso de rede falso (0, 50, 100, 150, 250 ms) |
| F3 | Liga e desliga a predição |
| F4 | Liga e desliga a compensação de atraso da esquiva |
| F5 | Heróis falsos na sala (0, 9, 24, 49) |
| F6 | Perda de pacotes (0, 2, 5%) |
| F7 | Mostra onde o servidor vê o seu herói |

## Onde está cada coisa

- `src/sim`: regras do herói e dados do inimigo. Funções puras, iguais no servidor e no cliente.
- `src/server`: o servidor. Recebe só botões, simula tudo, manda retratos da sala.
- `src/client`: predição, correção, interpolação, desenho e medidores.
- `src/net`: tipos de pacote e a fila do atraso falso.

Os resultados medidos estão em `docs/04_Sistemas/Arquitetura Online.md`.
