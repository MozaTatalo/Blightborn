---
tags: [blightborn, sistema, ui, arte]
status: em-progresso
---

# Retratos e Diálogos

## Objetivo
Dar um rosto a cada personagem. O retrato aparece em dois lugares: na HUD, no canto superior esquerdo ao lado da vida e do fôlego, e na caixa de diálogo, mostrando quem está falando (herói, NPC ou criatura). Quem usa capuz, máscara ou elmo fechado tem isso como "rosto": é o que o jogador reconhece.

> [!info] Retratos provisórios
> Os retratos atuais são closes do próprio sprite, gerados por `tools/art/gen_portraits.py`. Estão ali só para ocupar o lugar. Os definitivos entram trocando o arquivo, sem mexer em código.

## Como trocar um retrato
1. Salve a imagem em `assets/portraits/` com o **id do personagem** como nome (tabela abaixo), em PNG.
2. Abra o projeto no Godot uma vez (ele importa a imagem) e gere o `.exe` de novo.

| Item | Valor |
|---|---|
| Pasta | `assets/portraits/` |
| Nome | `<id>.png` (ex.: `wanderer.png`) |
| Formato | PNG **quadrado**, fundo transparente ou já com fundo |
| Tamanho | qualquer quadrado de 64×64 para cima; o jogo reduz para 64×64 ao carregar |
| Ideal em pixel art | exatamente 64×64, sem suavização |
| Enquadramento | busto: cabeça e ombros, rosto no centro, olhando levemente para a direita |
| Luz | do alto à esquerda, como nos sprites |

A caixa de diálogo mostra o retrato em 64×64 e a HUD em 32×32 (metade exata). Por isso o rosto precisa ler bem pequeno: formas grandes, pouco detalhe fino, a cor de identidade do personagem bem visível.

## Quem é quem (guia para os retratos)
Cada personagem tem uma forma de cabeça, uma cor e um sinal que não se repetem. O retrato precisa manter os três para bater com o sprite.

| id | Personagem | Forma da cabeça | Cores | Sinais que não podem faltar |
|---|---|---|---|---|
| `wanderer` | O Andarilho | Elmo fechado de prata: viseira em bico com duas fendas de visão, crista de ouro e penacho carmesim (o elmo é o "rosto" dele) | Prata, azul-noite, carmesim | O olho esquerdo, cego e branco, brilhando dentro da fenda; respiros na bochecha direita da viseira; cachecol carmesim no pescoço; guarda-pescoço em pé no espaldar esquerdo |
| `penitent` | A Penitente | Capuz alto e pontudo de marfim; olhos à mostra e meia-máscara de ferro do nariz ao queixo | Marfim, ouro, carmesim | Olhos abertos e fundos com duas lágrimas de sangue seco escorrendo até a máscara, fresta de respirar na máscara, filete de ouro na borda do capuz, auréola de ouro com raios e três velas acesas atrás da cabeça |
| `husk` | Carcaça | Caveira meio descarnada, coroa de três chifres de osso | Verde podre, roxo da praga, amarelo aceso | Órbitas fundas com um olho amarelo aceso no fundo de cada uma, buraco do nariz, maxilar caído com duas fileiras de dentes, tumores roxos e espinhos de osso atrás dos ombros |
| `collector` | A Coletora | Chapéu azul-escuro de aba larga e ponta torta | Verde-petróleo, carmesim, ouro | Testa enfaixada, o olho direito bem aberto, moeda de ouro costurada sobre o esquerdo, nariz comprido, sorriso torto, cachecol carmesim no pescoço (não no rosto), colar de moedas, o corvo no ombro ou na trouxa |

> [!tip] Para gerar com IA
> Descreva o busto com os itens da linha do personagem, peça "pixel art, retrato de busto, fundo escuro liso, luz do alto à esquerda, paleta limitada" e gere quadrado. Se sair grande (512 ou 1024), pode salvar direto: o jogo reduz.

## Regras
- **Um id, um rosto.** O id do retrato é o mesmo usado nas falas (`SpeakerCatalog`) e, nos heróis, o id da ficha (`HeroData.id`).
- **Sem arquivo, sem erro.** Se o PNG não existir, a moldura aparece vazia.
- **A moldura tem a cor do personagem** (`HeroData.glow_color` nos heróis; tabela do `SpeakerCatalog` nos demais) e fica vermelha por um instante quando o herói apanha.
- **Diálogo trava o jogo como um menu**: o herói fica parado e ninguém interage enquanto a caixa está aberta.
- **Controles do diálogo**: E / Enter / ataque completam a fala ou passam para a próxima; Esc pula tudo.

## Como fazer
- **Personagem novo que fala**: acrescente o id em `SpeakerCatalog.OTHERS` (nome e cor), ponha `assets/portraits/<id>.png` e inclua uma linha na tabela acima.
- **Nova conversa**: monte as falas com `DialogueBox.line(id, texto)`, chame `dialogue.play(falas)` e espere `dialogue.finished`. Exemplo em `src/actors/npcs/collector_talk.gd` e `lobby.gd`.
- **Retrato provisório de personagem novo**: marque a cabeça no gerador (`scene.mark("head", ...)`), defina `PORTRAIT` e `build_scene`, registre em `gen_portraits.CHARACTERS` e rode `python tools/art/gen_portraits.py`. Atenção: o script sobrescreve os retratos listados.

## Onde está no código
| Peça | Arquivo |
|---|---|
| Carrega e reduz os retratos | `src/ui/portraits/portrait_catalog.gd` |
| Moldura | `src/ui/portraits/portrait_frame.gd` |
| Retrato na HUD | `src/ui/hud/hud_bars.gd` |
| Caixa de diálogo | `src/ui/dialogue/dialogue_box.gd` |
| Nomes e cores de quem fala | `src/ui/dialogue/speaker_catalog.gd` |
| Falas da Coletora | `src/actors/npcs/collector_talk.gd` |

## Parâmetros ajustáveis
| Parâmetro | Valor inicial | Observação |
|-----------|---------------|------------|
| Tamanho guardado | 64 px (`PortraitCatalog.SIZE`) | Tamanho na caixa de diálogo |
| Tamanho na HUD | 32 px (`hud_bars.PORTRAIT_SIZE`) | Manter metade ou igual ao guardado |
| Velocidade do texto | 48 letras/s (`DialogueBox.CHARS_PER_SECOND`) | |

## Dependências
- [[Pipeline de Arte]] — sprites e retratos provisórios
- [[Lobby e Fluxo de Jogo]] — a Coletora e os menus
- [[O Andarilho]], [[A Penitente]], [[Carcaca]]

## Pendências / Questões
- Retratos definitivos (o Italo vai gerar).
- Variações de expressão por fala (ex.: `wanderer_ferido.png`).
- Falas de criaturas e de heróis fora do Refúgio (a Carcaça já tem retrato e nome, mas ainda não fala).
- Fonte pixel própria para o texto.
