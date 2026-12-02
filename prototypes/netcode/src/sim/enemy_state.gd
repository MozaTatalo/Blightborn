class_name EnemyState
extends RefCounted
## Um inimigo da sala. Só o servidor pensa por ele; o cliente recebe o
## resumo (posição, estado, vida) e desenha.

enum { ROAM, CHASE, WINDUP, ACTIVE, RECOVER, STAGGER, DEAD }

const SPEED := 46.0
const ROAM_SPEED := 18.0
const AGGRO_X := 150.0
const AGGRO_Y := 84.0
const ATTACK_RANGE := 26.0
const HEIGHT_TOLERANCE := 30.0
## Antecipação de 0,55 s: é o aviso para o jogador e o que absorve o atraso da rede.
const WINDUP_TICKS := 33
const ACTIVE_TICKS := 7
const RECOVER_TICKS := 45
const STAGGER_TICKS := 18
const RESPAWN_TICKS := 300
const LUNGE := 130.0
const REACH := 34.0
const DAMAGE := 12
const MAX_HP := 60

var id: int = 0
var pos := Vector2.ZERO
var home_x: float = 0.0
var min_x: float = 0.0
var max_x: float = 0.0
var facing: int = -1
var state: int = ROAM
var timer: int = 0
var hp: int = MAX_HP
var target: int = -1
## Conta os ataques: cada golpe só acerta cada herói uma vez.
var attack_id: int = 0


func enter(next: int) -> void:
	state = next
	timer = 0
