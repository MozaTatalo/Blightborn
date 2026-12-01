class_name SkillStrike
extends RefCounted
## Um acerto de golpe ou habilidade: onde nasce, que forma tem e o que causa.
## Sem lógica: quem executa é o [StrikeArea].
##
## Três formas cobrem tudo que as classes fazem hoje:
## [b]FRONT[/b] (círculo à frente do herói), [b]AROUND[/b] (círculo em volta
## dele) e [b]BOLT[/b] (projétil que voa em linha reta).

enum Shape { FRONT, AROUND, BOLT }

var shape: Shape = Shape.FRONT
var damage: int = 10
## Raio do acerto (px em tela).
var radius: float = 14.0
## FRONT: distância do centro do acerto até o herói. BOLT: de onde o projétil sai.
var distance: float = 18.0
## Espera (s) depois do começo da fase ativa.
var delay: float = 0.0
var knockback: float = 100.0
## Quebra a postura de inimigo que está atacando.
var heavy: bool = false
## Mal que o acerto deixa no alvo: [code]&"bleed"[/code], [code]&"burn"[/code] ou vazio.
var affliction: StringName = &""

## BOLT: velocidade (px/s) e alcance (px).
var speed: float = 260.0
var reach: float = 150.0
## BOLT: desvio (graus) em relação à mira; leques usam vários acertos.
var spread: float = 0.0
## BOLT: atravessa os alvos em vez de parar no primeiro.
var pierce: bool = false

## Impacto de quem bate (congelamento e tremor) quando o acerto conecta.
var hitstop: float = 0.05
var shake: float = 0.25
