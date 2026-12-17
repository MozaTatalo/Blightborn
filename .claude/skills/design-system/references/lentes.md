# Lentes de especialista

Cada lente é o que um especialista checaria. Você aplica a lente aqui mesmo
(sem subagente) e escreve a visão de cada papel num bloco curto com o nome do
papel. Quando dois papéis puxam para lados diferentes (sensação x aviso de
ataque, profundidade x leitura, design x viabilidade), mostre as duas posições
e deixe o Italo escolher.

## Roteamento (seção Regras)

| Tipo de sistema | Papel principal | Apoio |
|---|---|---|
| Base/infra (rede, salvar, cenas) | sistemas | programação de jogo, engine |
| Combate, dano, vida | game design | sistemas (fórmulas), IA (inimigos), arte (retorno do golpe) |
| Economia, saque, loja | economia | sistemas (curvas), game design (ciclo) |
| Progressão, XP, árvore | game design | sistemas (curvas), economia (onde gasta) |
| Diálogo, missão, lore | game design | narrativa, roteiro, arte |
| HUD e menus | game design | UX, programação de interface, arte |
| Som | game design | direção de som |
| IA e comportamento | game design | IA, sistemas (pontuação) |
| Mapa e salas | game design | level design, mundo (lore) |
| Câmera, controles | game design | UX, programação de jogo |
| Animação e movimento | game design | arte (poses), programação de jogo (sensação) |
| Efeitos visuais | game design | arte (estética PixelLab), técnico (custo) |
| Herói (atributos, classe) | game design | arte, narrativa, sistemas (fórmulas) |

## Papéis

- **game design**: o ciclo que o sistema serve; as decisões do jogador e o que
  torna cada uma interessante; o que o jogador NÃO pode fazer.
- **sistemas**: regras precisas a ponto de programar; todo estado e toda
  transição válida (aponte a que falta ou é impossível); matriz quando
  elementos combinam; laços de reforço.
- **economia**: de onde entra e para onde sai (cinzas, ataduras, XP); preço x
  progressão; compra dominante.
- **IA**: o que o inimigo percebe e decide; aviso de ataque legível no pixel
  art; janela de reação; custo de processamento.
- **programação de jogo**: independente de FPS, buffer de comando, o que é
  ajustável sem código (`@export`, `.tres`), o que fica no servidor (jogo é só
  online: quem manda na vida e no dano é o servidor).
- **UX**: o mais importante é o mais visível; todo ato tem retorno; nada só
  por cor; teclas remapeáveis; texto legível em 640x360.
- **arte**: retorno visual de cada evento; vista lateral e escala do Aurélio;
  estética dark do PixelLab; nada flutuando.
- **narrativa / roteiro**: o que o sistema conta; tom adulto e cruel; nomes
  simples dados pelo povo do Refúgio (nada épico).
- **level design**: os espaços que o sistema pede; ritmo da sala; salas
  abarrotadas com quantidade fixa.
- **som**: como cada evento soa e por quê; prioridade de mixagem de um aviso.

## Lente de sistemas (Fórmulas, Casos-limite, Parâmetros)

**Fórmulas**
- Toda fórmula completa: expressão, tabela de variáveis, saída, exemplo real.
- **Faça as contas nos limites**: cada variável no mínimo, no máximo e em 0
  (nível 1 e 80, sem equipamento, defesa 0, chance 0 e acima de 100%).
  Aponte entrada que dá valor inútil: divisão por zero, dano negativo,
  resultado sem teto, uma variável que anula outra. Mostre a entrada que
  quebra e ofereça opções; nunca conserte calado.
- **Laços de reforço**: nomeie cada laço positivo (quem ganha, ganha mais) e
  diga se é de propósito e o que segura.
- **Custos**: tempo para pagar no começo, meio e fim; toda entrada tem saída.

**Casos-limite**: percorra regras e fórmulas: zero, máximo, fora da faixa,
duas regras ao mesmo tempo, ordem de eventos simultâneos, rede (cliente x
servidor, atraso), morte no meio. Procure estratégia degenerada (laço
repetível com ganho sem fim, escolha sempre certa).

**Parâmetros**: cada variável ajustável da tabela vira parâmetro com faixa
segura, o que quebra se alto, o que quebra se baixo. Aponte os que interagem.
Parâmetro de outro sistema é linkado, não copiado.

## Lente de QA (Critérios de aceite)

- Cobertura: um critério por regra e por fórmula; caso-limite perigoso ganha o
  seu.
- Testável sozinho: DADO/QUANDO/ENTÃO com ENTÃO medível (número, estado,
  evento visível). "Fica equilibrado" não é testável: reescreva com número ou
  mande para pergunta de teste jogando.
- Fórmula testa um valor de borda (0, teto) e um típico.
- Pelo menos um critério cruza com outro sistema.
- Marque `[auto]` ou `[jogando]`.

## Lente de direção criativa (Fantasia e checagem final)

- Fantasia: 2 ou 3 opções, cada uma presa a um momento do jogador e a um
  pilar citado, no tom grimdark do jogo.
- Checagem final, relendo o arquivo gravado: cada seção serve os pilares?
  Aponte regra ou número que enfraquece um pilar (ex.: "Desvantagem
  constante", "não é power fantasy") com a seção onde está. Pilar servido só
  por texto bonito e por nenhuma regra é achado. Veredito: APROVA,
  RESSALVAS ou REJEITA.
- Não muda número nem código na checagem: o achado volta para a seção.
