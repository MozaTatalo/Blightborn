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
- **Mochila:** provisões (ataduras e vela votiva) e peças de equipamento soltas. Fora do Refúgio a atadura mostra quantas o herói leva; o resto do estoque aparece na ficha.
- **Casas de equipamento:** Arma, Cabeça, Corpo, Mãos, Pés, Amuleto, Anel. Uma peça por casa; vestir outra devolve a anterior à mochila.
- **Trocar de equipamento:** só no Refúgio e no Pátio de Treino. No mundo o inventário só mostra.
- **Online:** a conta do servidor manda. O jogo aplica na hora e o servidor confirma (pedidos `equip` e `unequip`); o herói oficial é refeito com os bônus das peças.

## HUD
Com o inventário, o alto da tela ficou só com o medidor da praga no meio (Refúgio) e o nome da sala e os abates à direita (mundo). Saíram: "CINZAS", e o bloco da direita ("Online", praga, evento e chefe global), que repetia o medidor. O aviso da direita só aparece quando há problema: conectando, reconectando ou offline.

## Parâmetros
| Parâmetro | Valor | Onde |
|---|---|---|
| Casas de equipamento | 7 | `GearData.Slot` |
| Espaços da mochila na tela | 16 (8 × 2) | `InventoryScreen.BAG_COLUMNS/BAG_ROWS` |
| Tecla | I | ação `inventory` |

## Provisório
- **Não há equipamento de verdade ainda.** As três peças do `GearCatalog` (Lâmina, Capuz e Amuleto "de Teste") existem só para exercitar a tela; chegam pela linha "Ganhar equipamento de teste" do Pátio de Treino. Nomes das casas e quantas são também são primeira passada.
- Ninguém solta, vende ou fabrica equipamento.
- Sem ícones: o engaste mostra as iniciais do item até existir `assets/ui/items/<id>.png` (PNG quadrado, fundo transparente, ~64×64; `ash.png` para as cinzas).
- A mochila não rola: cabem 16 tipos de item.

## Implementação
- Dados: `src/systems/gear/` (`GearData`, `GearCatalog`). Os bônus usam as chaves do `HeroStats`.
- Conta: `AccountState.gear` (peça → quantas) e `AccountState.equipped` (herói → casa → peça); `HeroLoadout.gear` leva as peças vestidas pela rede.
- Tela: `src/ui/inventory/inventory_screen.gd`, aberta pelo autoload `InventoryLayer` (`src/core/app/inventory_layer.gd`).
- Teste: `tools/tests/inventory.gd`.

Ver também [[Progressao e Recursos]], [[Lobby e Fluxo de Jogo]] e [[Arquitetura Online]].
