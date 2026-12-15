class_name HangRope
extends Node2D
## A corda do condenado: do braço da forca ([code]gibbet_bare[/code]) até o
## pescoço da Carcaça pendurada ([member Enemy.hanged]). Quando ela desce
## (a Sentença a soltou, ou alguém a matou na corda) sobra só o toco no
## braço da forca. Só desenho: nasce com a animação "hang", também no boneco
## do cliente.

## Gancho do braço da forca, relativo ao pé dela (forca sem espelhar).
const HOOK := Vector2(22.0, -86.0)
## Pescoço da Carcaça pendurada, relativo aos pés dela.
const NECK_HEIGHT := 59.0
const STUB := 9.0
const ROPE := Color(0.45, 0.32, 0.22)
const ROPE_DARK := Color(0.27, 0.18, 0.13)
const OUTLINE := Color(0.09, 0.07, 0.07)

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
	var top := Vector2(0.0, HOOK.y)
	var bottom := Vector2(0.0, HOOK.y + STUB) if _cut else Vector2(0.0, -NECK_HEIGHT)
	draw_line(top, bottom, OUTLINE, 4.0)
	var walked := 0.0
	var light := true
	while walked < bottom.y - top.y:
		var piece := minf(4.0, bottom.y - top.y - walked)
		draw_line(top + Vector2(0.0, walked), top + Vector2(0.0, walked + piece), ROPE if light else ROPE_DARK, 2.0)
		walked += piece
		light = not light
