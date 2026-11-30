class_name AttackData
extends Resource
## Dados de um golpe do combo. Sem lógica: só números para o designer ajustar.
##
## Fases (combate técnico, ver docs/04_Sistemas):
## [b]windup[/b] (antecipação, telegrafa o golpe) ->
## [b]active[/b] (hitbox ligado) ->
## [b]recovery[/b] (vulnerável; só a esquiva cancela).

@export var id: StringName = &"attack"
@export var animation: StringName = &"attack"
@export var damage: int = 10
@export_range(0.0, 1.0, 0.01, "suffix:s") var windup: float = 0.12
@export_range(0.0, 1.0, 0.01, "suffix:s") var active: float = 0.08
@export_range(0.0, 2.0, 0.01, "suffix:s") var recovery: float = 0.25
## Impulso (px/s no chão) dado para frente durante a fase ativa.
@export var lunge_speed: float = 40.0
## Se a esquiva pode cancelar a recuperação deste golpe.
@export var dodge_cancelable: bool = true


func total_duration() -> float:
	return windup + active + recovery
