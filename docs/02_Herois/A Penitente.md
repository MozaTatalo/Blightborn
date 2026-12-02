---
tags: [blightborn, heroi]
status: rascunho
---

# A Penitente

> [!quote] Frase da heroína
> *“Eu abri a porta. Agora eu fecho as que puder.”*

## Resumo
- **Papel em combate:** linha de frente; aguenta golpes e devolve com peso.
- **Recurso principal:** vida (e a paciência de esperar a abertura).
- **Dificuldade de uso:** alta. Cada golpe é lento e não tem volta.

## História
Era a irmã porteira de um convento que recusava os doentes. Numa noite de chuva abriu o portão para uma mãe com uma criança febril. Em uma semana o convento inteiro estava de pé de novo, do jeito errado. Ela fundiu o sino da capela na cabeça de um malho e pôs a meia-máscara de ferro sobre a boca que disse "entrem".

## Traumas
Acredita que merece cada golpe que leva. Na jogabilidade isso é o ramo **Penitência** (mais vida, mais tempo de pé depois de apanhar, cura ao fim de cada onda). O ramo **Fé Morta** é o que sobrou da devoção: força bruta e o hábito de recolher as cinzas dos mortos.

## Classes
Quatro armas, quatro jeitos de lutar, todos liberados e equiparados (regras e orçamento em [[Classes e Habilidades]]). Cada arma é um objeto do convento virado instrumento de castigo.

| Classe | Arma | De onde vem | Como joga |
|--------|------|-------------|-----------|
| **Carrasca** | malho de duas mãos | o sino da capela, fundido | a mais lenta e a que mais aguenta; combo de 3 golpes pesados |
| **Turiferária** | turíbulo de guerra | o incensário das missas, na corrente | arcos largos de brasa; queima vários de uma vez |
| **Disciplinante** | flagelo de ganchos | a disciplina com que se castigava | a mais rápida; alcance longo e fino, sangramento, pouca defesa |
| **Veladora** | círio processional | a vela das procissões dos mortos | chamas votivas de longe, lentas e fortes; ruim de perto |

| Classe | Vida | Fôlego | Velocidade | Esquiva | Combo (dano) |
|--------|------|--------|------------|---------|--------------|
| Carrasca | 135 | 90 | 60 | 28 | 14 · 16 · 30 |
| Turiferária | 120 | 95 | 62 | 26 | 10 · 11 · 20 + queimadura |
| Disciplinante | 110 | 100 | 68 | 22 | 6 · 6 · 7 · 14 + sangramento |
| Veladora | 105 | 95 | 60 | 24 | 9 · 9 · 17 (queima) |

## Habilidades
Custo em mana: I = 25, II = 50, III = 75, IV = 100. Recarga depois de usar: I = 3 s, II = 6 s, III = 10 s, IV = 18 s (precisa dos dois: mana e recarga).

| Classe | I | II | III | IV (suprema) |
|--------|---|----|-----|--------------|
| Carrasca | **Sentença**: o malho desce de uma vez | **Roda do Suplício**: dois giros completos | **Martírio**: investe de ombro e esmaga | **Juízo Final**: três marteladas; a última abre o chão em brasa |
| Turiferária | **Incenso Amargo**: giro de brasa em volta | **Brasa Viva**: arremessa o turíbulo, que estoura lá na frente | **Ladainha**: avança girando quatro vezes | **Auto de Fé**: fogueira que cresce em volta dela |
| Disciplinante | **Disciplina**: chicotada reta e longa | **Três Nós**: leque de três tiras e um estalo | **Via Dolorosa**: atravessa a fileira açoitando | **Paixão**: oito açoites em roda e um último |
| Veladora | **Chama Votiva**: chama grande que queima | **Círculo de Velas**: anel de fogo que empurra todos | **Procissão**: três chamas lentas que atravessam | **Vigília dos Mortos**: fogo para todos os lados |

A esquiva (invulnerável, devolve fôlego e mana no tempo certo) é comum às quatro.

## Árvore de talentos (exclusiva)
- **Ramo Penitência:** Cicatrizes (+12 de vida, 3 níveis) → Suportar (+0,25 s de invulnerabilidade depois de apanhar, 2) → Mortificação (+6 de cura por onda limpa, 2).
- **Ramo Fé Morta:** Peso do Malho (+10% de dano, 3) → Quebrar (+25% de empurrão, 2) → Dízimo das Cinzas (+15% de cinzas, 2).

## Combos desbloqueáveis
| Combo | Entrada | Requisito de desbloqueio | Efeito |
|-------|---------|--------------------------|--------|
| *(a definir)* | | | |

## Direção de arte
Inquisidora gótica. Capuz alto e pontudo de penitente, olhos à mostra com duas lágrimas de sangue seco e meia-máscara de ferro do nariz ao queixo (retrato em [[Retratos e Dialogos]]), auréola de ouro com raios e três velas votivas acesas atrás da cabeça, hábito de marfim com barra dourada em tiras sujas de sangue, escapulário carmesim, correntes cruzadas no peito, capa de marfim com forro carmesim, faixas ensanguentadas nos braços, descalça, malho de duas mãos com cintas de ouro, cravo e um turíbulo em brasa pendurado. A única figura clara num mundo escuro. Rastro do golpe cor de brasa. Gerada por `tools/art/gen_penitent.py`; as armas das outras classes (turíbulo, flagelo, círio) vêm de `tools/art/weapons.py` (mesmo esqueleto e poses do Andarilho; ver [[Pipeline de Arte]]).

## Relacionados
- [[Herois - Indice]]
- [[Classes e Habilidades]]
- [[Progressao e Recursos]]
