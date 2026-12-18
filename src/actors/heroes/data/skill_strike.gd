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
## Derruba o inimigo atingido (cai de costas e demora a levantar).
var knocks_down: bool = false
## Lança o inimigo para cima a esta velocidade (px/s); ele cai derrubado.
var launch: float = 0.0
## Malabarismo: se o alvo já está no ar, sobe de novo a esta velocidade
## (px/s) e cai devagar. 0 = não segura. Ver docs/04_Sistemas/Combate Aereo.md.
var juggle: float = 0.0
## Não soma no limite de golpes no ar do inimigo (F despertado: os tiques
## lançam em escada e o limite não pode cortar a habilidade no meio).
var air_free: bool = false
## Pega quem está caído no chão e tira ele de lá (uma vez por tombo; ver
## [member Enemy.otg_spent]). Sem isso, caído apanha mas não sai do chão.
var otg: bool = false
## O que o acerto faz com o corpo do alvo (arrastar, puxar, erguer...); ver
## [Displacement]. Vazio = só o empurrão de sempre.
var displace: Displacement
## Mal que o acerto deixa no alvo: [code]&"bleed"[/code], [code]&"burn"[/code] ou vazio.
var affliction: StringName = &""

## BOLT: velocidade (px/s) e alcance (px).
var speed: float = 260.0
var reach: float = 150.0
## BOLT: desvio (graus) em relação à mira; leques usam vários acertos.
var spread: float = 0.0
## BOLT: atravessa os alvos em vez de parar no primeiro.
var pierce: bool = false

## Efeito visual do acerto (ver [method Vfx.skill]). Vazio = escolhido pela
## forma: corte na frente, giro em volta, tremor se for pesado, pira se queima.
var fx: StringName = &""
## Duração (s) do efeito; 0 = a que o efeito já tem.
var fx_time: float = 0.0
## Som próprio deste acerto (ver [SkillSounds]); vazio = o do efeito.
var sound: StringName = &""

## Impacto de quem bate (congelamento e tremor) quando o acerto conecta.
var hitstop: float = 0.05
var shake: float = 0.25


## Efeito que este acerto mostra quando nasce.
func visual() -> StringName:
	if fx != &"":
		return fx
	if Affliction.is_fire(affliction) and shape == Shape.AROUND:
		return &"pyre"
	if shape == Shape.AROUND:
		return &"quake" if heavy else &"moon"
	return &"cleave" if heavy else &"slash"
