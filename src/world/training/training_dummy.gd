class_name TrainingDummy
extends Node2D
## Boneco de treino: um espantalho de saco e palha num poste. Leva qualquer
## golpe, balança e nunca cai. Mostra em cima a soma do dano da sequência
## (zera depois de [constant COMBO_GAP] sem apanhar).

const ENEMY_HURTBOX_LAYER := 16
const COMBO_GAP := 1.6
const WOOD := Color(0.30, 0.21, 0.14)
const WOOD_DARK := Color(0.19, 0.13, 0.09)
const SACK := Color(0.56, 0.48, 0.34)
const SACK_DARK := Color(0.40, 0.33, 0.23)
const ROPE := Color(0.25, 0.19, 0.12)
const RUST := Color(0.34, 0.24, 0.20)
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
	box.size = Vector2(20, 46)
	shape.shape = box
	shape.position = Vector2(0, -24)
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
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, _lean, Vector2.ONE)
	# Poste e travessa.
	draw_rect(Rect2(-2, -44, 4, 44), WOOD)
	draw_rect(Rect2(-2, -44, 1, 44), WOOD_DARK)
	draw_rect(Rect2(-14, -36, 28, 3), WOOD)
	# Tronco de saco, amarrado no meio.
	draw_rect(Rect2(-8, -38, 16, 24), SACK)
	draw_rect(Rect2(-8, -38, 3, 24), SACK_DARK)
	draw_rect(Rect2(-8, -27, 16, 2), ROPE)
	draw_rect(Rect2(-6, -14, 3, 4), SACK_DARK)
	draw_rect(Rect2(2, -14, 4, 5), SACK_DARK)
	# Cabeça de saco com os olhos costurados e um elmo velho por cima.
	draw_rect(Rect2(-6, -50, 12, 12), SACK)
	draw_rect(Rect2(-6, -50, 2, 12), SACK_DARK)
	draw_rect(Rect2(-3, -45, 2, 2), ROPE)
	draw_rect(Rect2(2, -45, 2, 2), ROPE)
	draw_rect(Rect2(-2, -41, 5, 1), ROPE)
	draw_rect(Rect2(-7, -53, 14, 4), RUST)
	draw_rect(Rect2(-5, -55, 10, 2), RUST)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _hits > 0:
		var fade := clampf((COMBO_GAP - _quiet) / 0.4, 0.0, 1.0)
		var label := "%d  ·  %d %s" % [_total, _hits, "golpe" if _hits == 1 else "golpes"]
		draw_string(_font, Vector2(-60, -64) + Vector2.ONE, label, HORIZONTAL_ALIGNMENT_CENTER, 120, 8, Color(0, 0, 0, 0.8 * fade))
		draw_string(_font, Vector2(-60, -64), label, HORIZONTAL_ALIGNMENT_CENTER, 120, 8, Color(TEXT, fade))


func _on_hit(hitbox: Hitbox) -> void:
	var source := hitbox.get_attacker() as Node2D
	var direction := source.global_position.direction_to(global_position) if source else Vector2.RIGHT
	var side := 1.0 if direction.x >= 0.0 else -1.0
	_lean_speed += side * (9.0 if hitbox.heavy else 5.0)
	_total += hitbox.damage
	_hits += 1
	_quiet = 0.0
	var chest := global_position + Vector2(0, -26)
	Vfx.sparks(chest, direction, 8 if hitbox.heavy else 4)
	Vfx.dust(global_position, 2)
	Vfx.damage_number(global_position + Vector2(0, -20), hitbox.damage, TEXT, hitbox.heavy)
