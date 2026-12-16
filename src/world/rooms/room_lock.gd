class_name RoomLock
extends StaticBody2D
## A tranca de uma passagem do mundo aberto ([WorldKeys]): na porta lateral,
## o portão levadiço das raids descido (a mesma folha do [RoomGate], por
## cima da fachada [code]gate_raid[/code]); no vão do teto e no poço, uma
## grade de ferro deitada. É parede só para quem ainda não venceu a raid que a
## abre (a barreira fica numa camada própria, que só o herói dessa conta
## enxerga); para quem venceu, a grade nem aparece.
##
## [param rect] é a barreira, em coordenadas da sala (ver
## [method RoomLayout.lock_rect]). No servidor só a colisão importa.

const IRON := Color(0.16, 0.15, 0.17)
const IRON_LIGHT := Color(0.34, 0.33, 0.36)
const RUST := Color(0.36, 0.2, 0.12)

var collision_only: bool = false
var key: StringName = &""
var _rect: Rect2
var _across: bool = false
## Porta lateral com fachada de portão: o pé do vão na borda da sala (x da
## borda, y do piso). [constant Vector2.INF] = desenha a grade antiga.
var _door_foot: Vector2 = Vector2.INF


func setup(rect: Rect2, lock_key: StringName, across: bool, door_foot: Vector2 = Vector2.INF) -> void:
	_rect = rect
	key = lock_key
	_across = across
	_door_foot = door_foot
	collision_layer = WorldKeys.bit(lock_key)
	collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.get_center()
	add_child(shape)


func _draw() -> void:
	if collision_only or WorldKeys.has(Profile.state, key):
		return
	if _across:
		# Grade deitada sobre o vão: barras de ponta a ponta e travessas.
		var y := _rect.position.y + 4.0
		for index: int in 3:
			draw_rect(Rect2(_rect.position.x, y + index * 3.0, _rect.size.x, 2.0), IRON)
			draw_rect(Rect2(_rect.position.x, y + index * 3.0, _rect.size.x, 1.0), IRON_LIGHT if index % 2 == 0 else RUST)
		var x := _rect.position.x + 4.0
		while x < _rect.end.x - 2.0:
			draw_rect(Rect2(x, y - 2.0, 3.0, 12.0), IRON)
			draw_rect(Rect2(x, y - 2.0, 1.0, 12.0), IRON_LIGHT)
			x += 14.0
		# O cadeado no meio.
		var lock := Vector2(_rect.get_center().x, y + 4.0)
		draw_rect(Rect2(lock + Vector2(-4.0, -3.0), Vector2(8.0, 8.0)), RUST)
		draw_rect(Rect2(lock + Vector2(-3.0, -7.0), Vector2(6.0, 4.0)), IRON_LIGHT, false, 1.0)
		return
	if _door_foot != Vector2.INF:
		# O portão levadiço descido, centrado na borda como a fachada.
		var sheet := RoomGate.SHEET
		var frame_size := Vector2(sheet.get_width() / float(RoomGate.FRAMES), sheet.get_height())
		var corner := Vector2(roundf(_door_foot.x - frame_size.x * 0.5), _door_foot.y - frame_size.y)
		draw_texture_rect_region(sheet, Rect2(corner, frame_size), Rect2(Vector2.ZERO, frame_size))
		return
	# Grade em pé na porta: barras de cima a baixo e travessas.
	var bars := 5
	for index: int in bars:
		var bar_x := _rect.position.x + index * 3.0 - 2.0
		draw_rect(Rect2(bar_x, _rect.position.y, 2.0, _rect.size.y), IRON)
		draw_rect(Rect2(bar_x, _rect.position.y, 1.0, _rect.size.y), IRON_LIGHT if index % 2 == 0 else RUST)
	var rung := _rect.position.y + 10.0
	while rung < _rect.end.y:
		draw_rect(Rect2(_rect.position.x - 3.0, rung, 16.0, 2.0), IRON)
		rung += 22.0
