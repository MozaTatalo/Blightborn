---
tags: [blightborn, sistema, inventario, equipamento, hud]
status: em-progresso
---

# Inventário e Equipamento

## Objetivo
Tirar da HUD o que não precisa estar sempre à vista e dar um lugar só para o que o herói tem: as cinzas, as provisões e o equipamento. Abre na tecla **I** (trocável na tela de controles, Esc).

## Regras
- **Onde abre:** no Refúgio, nas salas do mundo e no Pátio de Treino. O jogo não para: só o herói fica parado, e levar um golpe fecha a tela.
- **Cinzas:** a bolsa do canto mostra as guardadas no Refúgio. Fora dele aparece também "carregando": as recolhidas na saída atual, que se perdem na morte. As cinzas saíram do alto da HUD.
- **Tela (referência do Italo, 2026-12-08):** duas janelas lado a lado. À esquerda o herói: placa com nível, nome e classe; abas **Equipamentos** e **Acessórios** (tecla de usar item troca, ou ↑ até as abas); a figura de corpo inteiro com as casas da aba nas duas laterais; embaixo a casa grande (Arma ou Colar) e a ficha dos 9 atributos em duas colunas, com o que vem do equipamento em verde ("10 + 3"). À direita a mochila em grade 7 × 7 que rola, o nome do item escolhido (sem painel de explicação, pedido do Italo) e as cinzas.
- **Casas da aba Equipamentos (Italo, 2026-12-10):** à esquerda Cabeça, Corpo, Mãos e Pernas; à direita Capa e Cinto; Arma na casa grande. Pés e Ombros saíram da tela (a armadura já tem ombreiras e a calça já tem bota); os valores seguem no enum `GearData.Slot` só para não mexer nas contas salvas.
- **Ícones da ficha:** `assets/ui/stats/<chave>.png`, 48x48 (marca de 16 pontos), mesma regra e mesmo script das silhuetas (`tools/art/pixellab_raw/stats`).
- **Silhuetas:** casa vazia mostra, em aço cinza apagado, a peça que vai nela. Arte em `assets/ui/slots/<casa>.png` (head, body, hands, legs, cape, belt, weapon, amulet, ring, bracelet, earring), gerada no PixelLab (`create-image-pixflux`, saída guardada em `tools/art/pixellab_raw/slots`) e tratada por `python tools/art/slot_icons.py`. Regra de nitidez: a arte tem 3 px por ponto da tela do jogo (84x84 nas casas, 126x204 na casa grande) e é desenhada sempre nesse tamanho, então aparece 1:1 em 1080p, sem ampliar. Conferir com `tools/tests/slot_shots.gd`. Sem o PNG, o código ainda desenha um contorno simples.
- **Mochila:** provisões (ataduras e vela votiva) e peças de equipamento soltas. Fora do Refúgio a atadura mostra quantas o herói leva; o resto do estoque aparece na ficha.
- **Casas:** aba Equipamentos = Arma (1 só, sem escudo), Cabeça, Corpo, Mãos, Pés, Ombros, Capa, Cinto, Pernas. Aba Acessórios = Colar (casa grande, peça mais forte), 2 Anéis, 2 Pulseiras, 2 Brincos. Uma peça por casa; anel, pulseira e brinco vão na primeira casa livre do par (com as duas cheias, troca a primeira). Vestir outra devolve a anterior à mochila.
- **Trocar de equipamento:** só no Refúgio e no Pátio de Treino. No mundo o inventário só mostra.
- **Online:** a conta do servidor manda. O jogo aplica na hora e o servidor confirma (pedidos `equip` e `unequip`); o herói oficial é refeito com os bônus das peças.

## HUD
Com o inventário, o alto da tela ficou só com o selo da região no meio (ver [[Lobby e Fluxo de Jogo]]) e o nome da sala e os abates à direita (mundo). Saíram: "CINZAS", e o bloco da direita ("Online", praga, evento e chefe global), que repetia o medidor. O aviso da direita só aparece quando há problema: conectando, reconectando ou offline.

## Parâmetros
| Parâmetro | Valor | Onde |
|---|---|---|
| Casas de equipamento | 16 (9 + 7) | `GearData.Slot` (casas novas só no fim do enum) |
| Mochila à mostra | 49 (7 × 7), rola | `InventoryScreen.BAG_COLUMNS/BAG_VISIBLE_ROWS` |
| Tecla | I | ação `inventory` |

## Provisório
- **Não há equipamento de verdade ainda.** As peças do `GearCatalog` (Lâmina, Capuz, Colar e 2 Anéis "de Teste") existem só para exercitar a tela; chegam pela linha "Ganhar equipamento de teste" do Pátio de Treino. Ombros, Capa, Cinto e Pernas foram leitura da referência pelo Claude (o Italo pode trocar).
- Ninguém solta, vende ou fabrica equipamento.
- Sem ícones: o engaste mostra as iniciais do item até existir `assets/ui/items/<id>.png` (PNG quadrado, fundo transparente, ~64×64; `ash.png` para as cinzas).
- Ícones da ficha: PixelLab generate-image-v2 (32 px, paleta preto e branco; cada chamada = 10 gerações e devolve 64 variações), em `assets/ui/stats/<chave>.png`. Recuperação de HP = coração enfaixado da mesma leva da Vida.

## Implementação
- Dados: `src/systems/gear/` (`GearData`, `GearCatalog`). Os bônus usam as chaves do `HeroStats`.
- Conta: `AccountState.gear` (peça → quantas) e `AccountState.equipped` (herói → casa → peça); `HeroLoadout.gear` leva as peças vestidas pela rede.
- Tela: `src/ui/inventory/inventory_screen.gd`, aberta pelo autoload `InventoryLayer` (`src/core/app/inventory_layer.gd`).
- Figura do meio: `assets/portraits/<nome>_corpo.png` (ex.: `aurelio_corpo.png`; PNG transparente, ~700×960). O Italo recorta a arte ele mesmo; o retrato de cabeça sai dela com `python tools/art/cut_head.py aurelio 368 62 180` (Abigail: `abigail 340 90 300`). Os originais de fundo branco ficam em `assets/portraits/<nome>_original.jpg`.
- Teste: `tools/tests/inventory.gd`.

Ver também [[Progressao e Recursos]], [[Lobby e Fluxo de Jogo]] e [[Arquitetura Online]].
