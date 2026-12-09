---
tags: [blightborn, sistemas, online]
status: rascunho
---

# Mundo Vivo Online

Resumo do design que desenvolve as mecânicas aprovadas pelo Italo em 2026-12-02 a partir da [[Pesquisa - Mecanicas Diferentes]].
Versão completa: [Blightborn: mundo vivo online (design)](https://claude.ai/artifact/Fz4R6qPDtTa3jBhd3xzuV1).

Atualizado em 2026-12-02 com a segunda rodada de decisões do Italo. Itens marcados com (decidido) vieram dele; o resto é proposta.

## Princípio

- Um servidor só (decidido). O jogo é só online.
- Tudo que é "do mundo" pertence à região, nunca ao jogador: praga, eventos, chefe global e obras são um estado único.
- No Mundo as salas são livres: todos que estão na sala se veem e lutam juntos, até cerca de 50 (decidido). Nas Missões só o grupo.

## Dois modos

- **Mundo:** regiões de salas interligadas, sempre abertas, mudam com o tempo.
- **Missões:** fases fixas escolhidas no Refúgio, objetivo claro, lore com diálogos e desfechos sempre iguais. Repetíveis (decidido): é o jeito de enfrentar uma facção que não está aparecendo no Mundo.

## Sair do Refúgio (decidido)

- Número fixo de poções de cura por saída, para Mundo ou Missão. No Refúgio compra mais ou repõe de um estoque.
- Morrer no Mundo perde os itens e as cinzas coletados desde a última saída. Voltar ao Refúgio salva tudo.

## Região viva

- **Praga (0 a 100) por região.** Sobe com o tempo e com mortes; desce com abates de criaturas da praga, focos destruídos e eventos vencidos.
- **Faixas:** Contida (saqueadores dominam, recursos abundantes), Disputada (as duas facções em guerra), Tomada (praga mais forte, recursos naturais apodrecem, materiais raros da praga).
- **Trava de 2 horas (decidido):** praga que domina a região fica 2 h sem poder baixar; praga vencida fica 2 h sem poder voltar.
- **Ecossistema:** nos mapas centrais, praga e saqueadores se atacam. A praga define a chance de o chefe ser criatura especial da praga ou saqueador especial.
- **Guerreiros aliados:** região mantida limpa ganha NPCs que limpam as primeiras salas.
- **Espólio da região limpa (decidido):** o jogador marca o ponto de retorno em uma região (só uma por vez). Quem já concluiu as missões dela recolhe um pacote fixo de recursos a cada X horas com a região limpa. O próximo contador só começa depois de recolher o atual.
- **Eventos de região:** Surto da Praga (praga muito baixa, decidido), Noite das Pragas, Invasão dos Saqueadores e outros, com prêmio próprio.

### Eventos de região (no jogo)
Quem manda é o servidor (`ServerRegion`). A região inteira recebe um evento por vez, com prazo de 10 minutos e meta de abates somada entre todos. Entre o fim de um e o começo do próximo passam 30 minutos. O evento é escolhido pelo estado da praga, e região travada (dominada ou vencida) não recebe evento.

| Evento | Quando | Meta | Durante | Vencer | Perder |
|---|---|---|---|---|---|
| Surto da Praga | praga em 15 ou menos | 25 abates | moradores voltam 2,5x mais rápido, cinzas x1,5, praga sobe 4x | praga -5, 15 cinzas | praga +25 |
| Noite das Pragas | praga em 45 ou mais | 40 abates | moradores voltam ~3x mais rápido, cinzas x2, praga sobe 2x | praga -15, 25 cinzas | praga +10 |
| Invasão dos Saqueadores | praga entre 15 e 45 | 30 abates | cinzas x1,5 | 20 cinzas | nada |

- Chefe vale 5 abates na meta.
- O prêmio vai para as cinzas guardadas (não se perde na morte) de quem deu pelo menos um golpe final no evento e está online quando ele acaba.
- A tela mostra o evento, o relógio e a meta, e avisa quando começa e como termina.
- No Refúgio, a praga se lê no **farol da praga** do pátio (interagir abre o painel) (número, tubo com as marcas das faixas em 30 e 70, o estado, a trava de 2 h e o evento em curso), no farol, no sino e no estandarte; na tela fica só o selo pequeno (ver [[Lobby e Fluxo de Jogo]]).
- Na Invasão só abate de Saqueador conta para a meta; nos outros dois, só o de criatura da praga.
- Todos os números são provisórios e ficam no topo de `src/net/server/server_region.gd`.
### Saqueadores (no jogo)
A segunda facção. Atacam o herói e a praga, e a praga os ataca: cada inimigo persegue o alvo mais perto que não seja da própria facção (`Enemy.faction`), e golpes não ferem a mesma facção.

- **Onde vivem:** nas salas centrais (Cisterna Seca e Adarve). Não aparecem em missões.
- **Estado da região:** com a praga Tomada (acima de 70) eles somem; Contida ou Disputada, ficam de pé. Na Invasão dos Saqueadores vêm os reforços, inclusive na Estrada dos Enforcados, e voltam ~3x mais rápido.
- **Briga sem herói:** quem cai pela mão da outra facção não dá cinzas nem XP a ninguém. Saqueador derrubando criatura baixa a praga em 0,25; criatura derrubando Saqueador a levanta em 0,25.
- **Abater um Saqueador** dá cinzas e XP, mas não baixa a praga.
- **Números:** 42 de vida, 9 de dano, mais rápido e com aviso mais curto que a carcaça (`src/actors/enemies/raider/raider.tscn`).
- **Visual provisório:** usa o sprite da carcaça tingido de vermelho até o Italo fazer o sprite próprio.
- Teste: `godot --headless --fixed-fps 60 -s tools/tests/faction_feud.gd`.

- Teste das regras: `godot --headless -s tools/tests/region_events.gd`. No servidor local, o pedido `{"do":"debug_event","kind":1..3}` começa um evento na hora.

## Chefes

- **Global:** único por região, nasce de tempos em tempos, quase fim de jogo. Enfrentado ao mesmo tempo por todos os jogadores que estiverem na sala (decidido). Lápide com hora, golpe final e janela do próximo. Prêmio por participação.
- **Tipos:** Desmontável (só alguns), Fortaleza (parado, com períodos invulnerável), Caçador.

## Missões

- **Sinal de socorro:** aceso dentro da missão, aparece no Quadro de Chamados do Refúgio. Quem responde fica até o fim da missão e entra com metade das poções; poções são por pessoa (decidido).
- **Flagelos:** penitências opcionais, só nas missões.

## Elementos

- Um elemento por herói (Aurélio = Fogo). Golpes acumulam marca; elemento diferente em inimigo marcado gera reação com status novo.
- Criaturas têm elemento: fortes contra um, fracas contra outro.
- **Pendente com o Italo:** lista de elementos (mais de quatro), ordem de quem vence quem e lista de status (inclui sangramento).
- Sozinho não há item que dê segundo elemento (decidido); só inimigos e cenário aplicam outro elemento.
- Aparar fica como mecânica de um herói específico.

### Espólio da região limpa (no jogo)
Fica no mural das missões, abaixo delas. Quem manda é o servidor.

- **Quem pode:** quem já cumpriu ao menos uma vez cada missão da região (hoje o mundo tem uma região só, o Vale dos Enforcados).
- **Apoiar:** o jogador marca a região como a que apoia (só uma por vez). O relógio do espólio começa nessa hora.
- **Relógio:** só anda com a região limpa (praga Contida, abaixo de 30), mesmo com o jogador fora do jogo. Com a praga acima disso ele para.
- **Pacote:** a cada 4 h de região limpa, 30 cinzas guardadas e 2 ataduras no estoque.
- **Recolher para liberar:** o pacote fica esperando, não acumula, e o próximo só começa a contar depois de recolher.
- Números provisórios: `ServerRegion.SPOIL_HOURS`, `SPOIL_ASHES`, `SPOIL_BANDAGES`.

### Chefe global da região (no jogo)
**A Mãe das Carcaças** (nome provisório), no Ossário. Quase de fim de jogo. Quem manda é o servidor (`ServerRegion`).

- **Desperta 1 h depois de ser derrubada** e **fica até ser derrubada** (não vai embora sozinha). Em servidor novo, a primeira também espera 1 h.
- **Vida compartilhada:** 4000 de vida, uma só para a região inteira. Todos que estão na sala batem na mesma barra, e o que foi tirado continua tirado mesmo com a sala vazia ou o servidor reiniciado, enquanto ela está desperta.
- **Aviso para todos:** ao despertar, um aviso aparece para quem está no mundo, e o Refúgio mostra onde ela está, e a vida que resta. A Coletora comenta.
- **Derrubar:** a praga cai 20, e cada um que a feriu e está online recebe 80 cinzas guardadas, além do XP e das cinzas do abate para quem está na sala.
- Não aparece em missões.
- **Visual provisório:** o sprite do Colosso, maior e esverdeado, até o Italo fazer o dela.
- Números provisórios: `ServerRegion.BOSS_GAP`, `BOSS_HEALTH`, `BOSS_PLAGUE`, `BOSS_ASHES`; dano e velocidade em `src/actors/enemies/husk/plague_mother.tscn`.
- Teste: `godot --headless --fixed-fps 60 -s tools/tests/global_boss.gd`. No servidor local, o pedido `{"do":"debug_boss"}` a desperta na hora.

## Obras da região

Banco de investimento coletivo. Regra (decidido): ativa ao chegar a 100% de contribuição; segue ativa sem prazo enquanto ficar acima de 75%; abaixo disso é destruída e espera 2 h para ser reconstruída. Meta fixa, valores a definir. Exemplos: fogueira avançada, barricada, posto de guerreiros, torre do sino, forja de campanha.

### Obras (no jogo)
No Refúgio, o mural abre a lista (o caixote do canteiro saiu em 2026-12-09), junto do apoio à região. Cada confirmação doa 10 cinzas guardadas; a conta lembra quanto cada um já doou. Quem manda é o servidor (`ServerWorks`).

| Obra | Meta | Enquanto de pé |
|---|---|---|
| Fogueira Avançada | 150 cinzas | todos saem do Refúgio com +1 atadura (4 em vez de 3; quem responde a um sinal leva metade disso) |
| Barricada | 250 cinzas | a praga sobe 25% mais devagar |
| Torre do Sino | 200 cinzas | eventos vencidos pagam 50% a mais |

- **Ativa** ao chegar a 100% da meta. **Segue de pé** enquanto estiver em 75% ou mais. **Abaixo de 75% é destruída**, zera e espera 2 h para aceitar cinzas de novo.
- Obra de pé se desgasta por hora: 2,5% da meta com a praga Contida, 5% Disputada, 10% Tomada. Doar mantém (até 100%). Obra em construção não se desgasta.
- Metas, efeitos e desgaste são provisórios: `src/systems/works/work_catalog.gd` e `ServerWorks.DECAY_PER_HOUR`.
- Teste das regras: `godot --headless -s tools/tests/region_works.gd`.

## Refúgio que reage

Falas por prioridade: últimos minutos do jogador, momento da história, estado da região, conversa de fundo. Não vale dentro das missões.

### No jogo
- **A Coletora reage.** Antes da troca ela comenta, nesta ordem: o que o herói acabou de fazer (morreu, voltou andando, cumpriu missão, respondeu a um sinal, abandonou, derrubou chefe, evento vencido ou perdido), uma vez só; depois o estado da região (praga dominou ou foi vencida, evento em curso, faixa da praga, obra que ficou de pé ou caiu). Sem notícia, a frase de sempre.
- **Vozes do acampamento.** De tempos em tempos uma frase curta sobe da fogueira, das tendas ou das provisões. O que se ouve muda com a faixa da praga e com o evento em curso.
- **A chegada.** A linha sob "O REFÚGIO" fala da região quando há trava ou evento.
- Os fatos vêm do servidor (praga, eventos, obras, fim de missão); as falas são só texto, em `src/actors/npcs/refuge_talk.gd`, para o Italo reescrever. "Momento da história" ainda não existe.
- Só a Coletora fala: ainda não há outros NPCs no Refúgio.

## Fora por enquanto

- **Algozes:** removidos (decidido). Inimigos comuns são fracos demais para a promoção importar.
- **Trauma:** adiado (decidido). Desenho guardado no doc completo.

## Pendências

1. Lista de elementos, ordem e status (com o Italo).
2. Números: poções por saída, intervalo do espólio, meta de cada obra.
3. Custo técnico das salas livres com até 50 jogadores: servidor dedicado com autoridade e inimigos sincronizados. Decidir antes de escrever a IA dos inimigos e o mundo interligado.
4. Custo de morrer numa Missão.

## Acampamento (fogueira no meio do mapa) — 2026-12-09
Decisão do Italo. Sala pequena e segura (`breach_camp`), debaixo do rombo da Falha na Muralha: desce-se por baixo das tábuas do rombo (baixo + pulo) e sobe-se de volta pela escada de mão. Tem cabana, caixotes, guardas e a fogueira.

- A fogueira é a obra coletiva "Fogueira do Acampamento" (antiga Fogueira Avançada): a região junta 150 cinzas guardadas, no próprio Acampamento ou no mural do Refúgio. Acende em 100%, apaga abaixo de 75% e leva 2 h para poder reacender. Não se desgasta enquanto houver alguém no acampamento.
- Acesa: quem chega **guarda as cinzas que carrega** (como no Refúgio); sentando, pode **descansar** (vida cheia), **pegar ataduras do próprio estoque** até o limite de carga, mexer na **árvore**, trocar de **herói e arma** e de **equipamento** (inventário).
- **Não** é ponto de renascer, não tem loja e não dá atadura de graça. A obra não dá mais +1 atadura na saída do Refúgio.
- Código: `BreachCamp`, `RoomLayout.add_camp_fire/add_bystander`, `CampFireMenu`, `NetServer._camp_request/_bank_at_camps`, `ServerWorks.held`. Números provisórios.
- Para depois: Finalização (uma por herói) e Elite (bônus dos inimigos em raid de dificuldade maior).
