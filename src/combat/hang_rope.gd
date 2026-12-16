class_name HangRope
extends Node2D
## A corda do condenado: do braço da forca ([code]gibbet_bare[/code]) até o
## pescoço da Carcaça pendurada ([member Enemy.hanged]). Quando ela desce
## (a Sentença a soltou, ou alguém a matou na corda) sobra só o toco no
## braço da forca. Só desenho: nasce com a animação "hang", também no boneco
## do cliente.

## Gancho do braço da forca, relativo ao pé dela (forca sem espelhar).
const HOOK := Vector2(22.0, -86.0)
## Onde a corda desenhada na Carcaça pendurada começa (alto do quadro), acima dos pés.
const NECK_HEIGHT := 70.0
const STUB := 9.0
const ROPE := Color(0.427, 0.302, 0.204)
const OUTLINE := Color(0.067, 0.047, 0.043)

var _enemy: Enemy
var _cut: bool = false


static func attach(to: Enemy) -> HangRope:
	var rope := HangRope.new()
	rope.name = "HangRope"
	rope._enemy = to
	rope.z_index = -1
	rope.top_level = true
	to.add_child(rope)
	rope.global_position = to.global_position
	return rope


func _process(_delta: float) -> void:
	if not _cut and is_instance_valid(_enemy):
		global_position = _enemy.global_position  # depois de cortada, o toco fica na forca
	if not _cut and (not is_instance_valid(_enemy) or not _enemy.is_hanging()):
		_cut = true
		queue_redraw()


func _draw() -> void:
	# Mesma corda do desenho da Carcaça pendurada: 2 px lisos com contorno.
	var side := -1.0 if is_instance_valid(_enemy) and _enemy.facing.x < 0.0 else 1.0
	var x := 0.5 + 0.5 * side
	var top := Vector2(x, HOOK.y)
	var bottom := Vector2(x, HOOK.y + STUB) if _cut else Vector2(x, -NECK_HEIGHT)
	draw_line(top, bottom, OUTLINE, 4.0)
	draw_line(top, bottom, ROPE, 2.0)
