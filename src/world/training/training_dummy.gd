class_name TrainingDummy
extends Node2D
## Boneco de treino: um espantalho de saco e palha num poste. Leva qualquer
## golpe, balança e nunca cai. Mostra em cima a soma do dano da sequência
## (zera depois de [constant COMBO_GAP] sem apanhar).

const ENEMY_HURTBOX_LAYER := 16
const COMBO_GAP := 1.6
## Peça do atlas de cenário que desenha o boneco (a introdução usa o corpo
## amarrado no poste, [code]stake_body[/code]).
@export var prop: StringName = &"training_dummy"
## Tamanho da caixa que apanha (px), com o pé na origem.
@export var hurt_size: Vector2 = Vector2(24, 58)
## Sem desenho, número nem faísca (a cópia do servidor).
@export var quiet: bool = false
## Mostra a soma do dano em cima (o Pátio de Treino mostra; a introdução não).
@export var show_total: bool = true
const TEXT := Color(0.93, 0.88, 0.74)

var _hurtbox: Hurtbox
var _font: Font
## Inclinação do balanço (rad) e a velocidade dela: uma mola amortecida.
var _lean: float = 0.0
var _lean_speed: float = 0.0
var _total: int = 0
var _hits: int = 0
var _quiet: float = 0.0


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_hurtbox = Hurtbox.new()
	_hurtbox.collision_layer = ENEMY_HURTBOX_LAYER
	_hurtbox.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = hurt_size
	shape.shape = box
	shape.position = Vector2(0, -hurt_size.y * 0.5 - 1.0)
	_hurtbox.add_child(shape)
	add_child(_hurtbox)
	_hurtbox.hit_received.connect(_on_hit)


func _process(delta: float) -> void:
	# Mola: puxa de volta para o prumo e perde força aos poucos.
	_lean_speed += (-_lean * 90.0 - _lean_speed * 5.0) * delta
	_lean += _lean_speed * delta
	_quiet += delta
	if _quiet >= COMBO_GAP:
		_total = 0
		_hits = 0
	if not quiet:
		queue_redraw()


func _draw() -> void:
	if quiet:
		return
	draw_set_transform(Vector2.ZERO, _lean, Vector2.ONE)
	# O boneco é uma peça do atlas de cenário, com os pés na origem.
	var catalog := PropCatalog.shared()
	var region := catalog.prop_region(prop)
	draw_texture_rect_region(catalog.props_texture, Rect2(-catalog.prop_anchor(prop), region.size), region)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _hits > 0 and show_total:
		var fade := clampf((COMBO_GAP - _quiet) / 0.4, 0.0, 1.0)
		var label := "%d  ·  %d %s" % [_total, _hits, "golpe" if _hits == 1 else "golpes"]
		draw_string(_font, Vector2(-60, -82) + Vector2.ONE, label, HORIZONTAL_ALIGNMENT_CENTER, 120, 8, Color(0, 0, 0, 0.8 * fade))
		draw_string(_font, Vector2(-60, -82), label, HORIZONTAL_ALIGNMENT_CENTER, 120, 8, Color(TEXT, fade))


func _on_hit(hitbox: Hitbox) -> void:
	var source := hitbox.get_attacker() as Node2D
	var direction := source.global_position.direction_to(global_position) if source else Vector2.RIGHT
	var side := 1.0 if direction.x >= 0.0 else -1.0
	_lean_speed += side * (9.0 if hitbox.heavy else 5.0)
	_total += hitbox.damage
	_hits += 1
	if Affliction.is_fire(hitbox.affliction) and not quiet:
		BurningFx.kindle(self, Affliction.seconds(hitbox.affliction))
	_quiet = 0.0
	if quiet:
		return
	var chest := global_position + Vector2(0, -26)
	Vfx.sparks(chest, direction, (8 if hitbox.heavy else 4) + 4 * hitbox.crit_tier,
		&"fire" if Affliction.is_fire(hitbox.affliction) else &"")
	Vfx.dust(global_position, 2)
	Vfx.damage_number(global_position + Vector2(0, -20), hitbox.damage, TEXT, hitbox.heavy)
