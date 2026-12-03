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
- **Tela:** em cima, a ficha do herói à esquerda (nome, classe, nível e os números já com árvore e equipamento) e a figura de corpo inteiro no meio, com as casas de equipamento nas duas laterais. Embaixo a mochila em grade larga; no rodapé, o nome do item escolhido em uma linha (sem painel de explicação, pedido do Italo) e as cinzas.
- **Mochila:** provisões (ataduras e vela votiva) e peças de equipamento soltas. Fora do Refúgio a atadura mostra quantas o herói leva; o resto do estoque aparece na ficha.
- **Casas de equipamento:** Arma, Cabeça, Corpo, Mãos, Pés, Amuleto, Anel. Uma peça por casa; vestir outra devolve a anterior à mochila.
- **Trocar de equipamento:** só no Refúgio e no Pátio de Treino. No mundo o inventário só mostra.
- **Online:** a conta do servidor manda. O jogo aplica na hora e o servidor confirma (pedidos `equip` e `unequip`); o herói oficial é refeito com os bônus das peças.

## HUD
Com o inventário, o alto da tela ficou só com o selo da região no meio (ver [[Lobby e Fluxo de Jogo]]) e o nome da sala e os abates à direita (mundo). Saíram: "CINZAS", e o bloco da direita ("Online", praga, evento e chefe global), que repetia o medidor. O aviso da direita só aparece quando há problema: conectando, reconectando ou offline.

## Parâmetros
| Parâmetro | Valor | Onde |
|---|---|---|
| Casas de equipamento | 7 | `GearData.Slot` |
| Espaços da mochila na tela | 42 (14 × 3) | `InventoryScreen.BAG_COLUMNS/BAG_ROWS` |
| Tecla | I | ação `inventory` |

## Provisório
- **Não há equipamento de verdade ainda.** As três peças do `GearCatalog` (Lâmina, Capuz e Amuleto "de Teste") existem só para exercitar a tela; chegam pela linha "Ganhar equipamento de teste" do Pátio de Treino. Nomes das casas e quantas são também são primeira passada.
- Ninguém solta, vende ou fabrica equipamento.
- Sem ícones: o engaste mostra as iniciais do item até existir `assets/ui/items/<id>.png` (PNG quadrado, fundo transparente, ~64×64; `ash.png` para as cinzas).
- A mochila não rola: cabem 42 tipos de item.
- A ficha só mostra números que o jogo já tem (não há armadura nem crítico ainda).

## Implementação
- Dados: `src/systems/gear/` (`GearData`, `GearCatalog`). Os bônus usam as chaves do `HeroStats`.
- Conta: `AccountState.gear` (peça → quantas) e `AccountState.equipped` (herói → casa → peça); `HeroLoadout.gear` leva as peças vestidas pela rede.
- Tela: `src/ui/inventory/inventory_screen.gd`, aberta pelo autoload `InventoryLayer` (`src/core/app/inventory_layer.gd`).
- Figura do meio: `assets/portraits/<nome>_corpo.png` (ex.: `aurelio_corpo.png`; PNG transparente, ~700×960). O Italo recorta a arte ele mesmo; o retrato de cabeça sai dela com `python tools/art/cut_head.py aurelio 368 62 180` (Abigail: `abigail 340 90 300`). Os originais de fundo branco ficam em `assets/portraits/<nome>_original.jpg`.
- Teste: `tools/tests/inventory.gd`.

Ver também [[Progressao e Recursos]], [[Lobby e Fluxo de Jogo]] e [[Arquitetura Online]].
