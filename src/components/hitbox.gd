class_name Hitbox
extends Area2D
## Área ofensiva, ligada só durante a fase ativa de um golpe.
##
## Configure a máscara de colisão para as camadas de [Hurtbox] que ela pode
## atingir (ex.: herói atinge "enemy_hurtbox"). Cada ativação acerta cada alvo
## no máximo uma vez.
##
## O hitbox fica na altura do corpo ([constant SideView.CHEST]): dá para
## escapar de um golpe pulando por cima dele.

## O golpe valeu (o alvo não estava invulnerável). Quem ataca usa isto para
## hitstop, tremor e som.
signal hit_landed(hurtbox: Hurtbox)

## Distância do centro do dono até o hitbox, na direção do golpe.
@export var reach: float = 14.0

var damage: int = 0
## Empurrão (px/s no chão) aplicado ao alvo.
var knockback: float = 0.0
## Golpe pesado: quebra a postura de quem está no meio de um ataque.
var heavy: bool = false
## Mal deixado no alvo ([code]&"bleed"[/code], [code]&"burn"[/code]) ou vazio.
var affliction: StringName = &""
## Golpe que derruba: o herói atingido cai de costas mesmo estando no chão.
var knockdown: bool = false
## Quem bate, quando o hitbox não pertence à cena dele (projéteis, áreas de
## habilidade). Vazio = o [member Node.owner].
var attacker: Node
var _already_hit: Array[Hurtbox] = []
## Ligado (vale desde o pedido; [member Area2D.monitoring] só muda no fim do passo).
var _active: bool = false


func _ready() -> void:
	monitorable = false
	monitoring = false
	area_entered.connect(_on_area_entered)


## Liga o hitbox com o dano e o empurrão do golpe atual.
func activate(attack_damage: int, attack_knockback: float = 0.0, is_heavy: bool = false) -> void:
	damage = attack_damage
	knockback = attack_knockback
	heavy = is_heavy
	_already_hit.clear()
	_active = true
	set_deferred("monitoring", true)


func deactivate() -> void:
	_active = false
	set_deferred("monitoring", false)


func save_state() -> Dictionary:
	return {
		"active": _active, "damage": damage, "knockback": knockback, "heavy": heavy,
		"affliction": affliction, "knockdown": knockdown, "hit": _already_hit.duplicate(),
	}


func load_state(state: Dictionary) -> void:
	damage = state["damage"]
	knockback = state["knockback"]
	heavy = state["heavy"]
	affliction = state["affliction"]
	knockdown = state.get("knockdown", false)
	_already_hit.assign(state["hit"])
	_active = state["active"]
	set_deferred("monitoring", _active)


## Quem responde pelo golpe (origem do empurrão e do dano).
func get_attacker() -> Node:
	return attacker if attacker != null else owner


## Posiciona o hitbox do lado para onde o dono está virado, na altura do corpo.
func aim(screen_dir: Vector2) -> void:
	position = screen_dir.normalized() * reach + SideView.CHEST


func _on_area_entered(area: Area2D) -> void:
	var hurtbox := area as Hurtbox
	if hurtbox == null or hurtbox.owner == get_attacker() or hurtbox in _already_hit:
		return
	# Inimigos da mesma facção não se ferem.
	var striker := get_attacker() as Enemy
	var struck := hurtbox.owner as Enemy
	if striker != null and struck != null and striker.faction == struck.faction:
		return
	_already_hit.append(hurtbox)
	if hurtbox.receive_hit(self):
		hit_landed.emit(hurtbox)
