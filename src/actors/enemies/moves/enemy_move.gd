class_name EnemyMove
extends Resource
## Um golpe do repertório de um inimigo. Sem lógica: só números para o
## designer ajustar. Quem escolhe o golpe é o estado Chase ([method
## Enemy.pick_move]) e quem executa é o estado Attack.
##
## Os tempos e o dano são frações dos números do próprio inimigo
## ([member Enemy.attack_windup], [member Enemy.attack_damage]...): o mesmo
## golpe serve à Carcaça e ao Saqueador, cada um com o seu peso.

@export var id: StringName = &"claw"
## Cuspe: em vez de ligar o golpe do corpo, solta um [AcidSpit].
@export var spit: bool = false

@export_group("Quando usar")
## Faixa de distância horizontal (px) até o alvo em que este golpe sai.
@export var min_range: float = 0.0
@export var max_range: float = 30.0
## Diferença de altura (px) tolerada; 0 = a do inimigo ([member Enemy.height_tolerance]).
@export var height: float = 0.0
## Distância (px) em que ele tenta se plantar para usar este golpe.
@export var engage: float = 22.0
## Espera (s) até poder repetir este golpe.
@export var cooldown: float = 0.0

@export_group("Peso")
@export var windup_scale: float = 1.0
@export_range(0.02, 1.0, 0.01, "suffix:s") var active: float = 0.12
@export var recovery_scale: float = 1.0
## Velocidade (px/s) com que avança durante a fase ativa.
@export var lunge: float = 0.0
@export var damage_scale: float = 1.0
@export var knockback_scale: float = 1.0
