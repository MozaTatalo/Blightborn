class_name Hitbox
extends Area2D
## Área ofensiva, ligada só durante a fase ativa de um golpe.
##
## Configure a máscara de colisão para as camadas de [Hurtbox] que ela pode
## atingir (ex.: herói atinge "enemy_hurtbox"). Cada ativação acerta cada alvo
## no máximo uma vez.

## Distância do centro do dono até o hitbox, na direção do golpe.
@export var reach: float = 14.0

var damage: int = 0
var _already_hit: Array[Hurtbox] = []


func _ready() -> void:
	monitorable = false
	monitoring = false
	area_entered.connect(_on_area_entered)


## Liga o hitbox com o dano do golpe atual.
func activate(attack_damage: int) -> void:
	damage = attack_damage
	_already_hit.clear()
	set_deferred("monitoring", true)


func deactivate() -> void:
	set_deferred("monitoring", false)


## Posiciona o hitbox na direção (em tela) para onde o dono está virado.
func aim(screen_dir: Vector2) -> void:
	position = screen_dir.normalized() * reach


func _on_area_entered(area: Area2D) -> void:
	var hurtbox := area as Hurtbox
	if hurtbox == null or hurtbox.owner == owner or hurtbox in _already_hit:
		return
	_already_hit.append(hurtbox)
	hurtbox.receive_hit(self)
