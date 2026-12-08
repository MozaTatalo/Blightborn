class_name RoomGate
extends StaticBody2D
## A grade que fecha a passagem da frente de uma sala de missão até o
## último morador cair. É parede enquanto está descida; aberta, sobe e
## some, e a parede recua para o fundo do vão: dá para entrar nele e
## esperar o grupo, mas não para sair andando.
##
## [param rect] é o vão da passagem, em coordenadas da sala. No servidor só
## a colisão importa ([member collision_only]).

const IRON := Color(0.16, 0.15, 0.17)
const IRON_LIGHT := Color(0.34, 0.33, 0.36)
const RUST := Color(0.36, 0.2, 0.12)
## Tempo (s) que a grade leva para subir.
const RISE_TIME := 0.7
## Quanto a grade entra na sala além da parede (px), para se ver de frente.
const INSET := 10.0

var collision_only: bool = false

var _rect: Rect2
var _shape: CollisionShape2D
## Quanto já subiu, de 0 (fechada) a 1 (sumiu).
var _risen: float = 0.0
var _opening: bool = false


func setup(rect: Rect2) -> void:
	_rect = rect
	_shape = CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	_shape.shape = box
	_shape.position = rect.get_center()
	add_child(_shape)
	set_process(false)


## Abre a passagem. [param instant]: já estava aberta quando se chegou.
func open(instant: bool = false) -> void:
	if _opening:
		return
	_opening = true
	# A parede recua para o fundo do vão.
	var step := RoomLayout.GATE_STEP
	var deep := Rect2(_rect.position.x + (0.0 if _rect.end.x <= 0.0 else step), _rect.position.y,
		_rect.size.x - step, _rect.size.y)
	(_shape.shape as RectangleShape2D).set_deferred(&"size", deep.size)
	_shape.set_deferred(&"position", deep.get_center())
	if collision_only:
		return
	if instant:
		_risen = 1.0
		queue_redraw()
		return
	Sfx.play(&"gate_open", -6.0)
	set_process(true)


func _process(delta: float) -> void:
	_risen = minf(_risen + delta / RISE_TIME, 1.0)
	queue_redraw()
	if _risen >= 1.0:
		set_process(false)


func _draw() -> void:
	if collision_only or _risen >= 1.0:
		return
	# A grade fica na boca do vão, do lado de dentro da sala.
	var x := _rect.end.x + 2.0 if _rect.end.x <= 0.0 else _rect.position.x - INSET
	var top := _rect.position.y
	var height := _rect.size.y * (1.0 - _risen)
	var bars := 4
	for index: int in bars:
		var bar_x := x + index * 3.0
		draw_rect(Rect2(bar_x, top, 2.0, height), IRON)
		draw_rect(Rect2(bar_x, top, 1.0, height), IRON_LIGHT if index % 2 == 0 else RUST)
	# Travessas.
	var rung := top + 10.0
	while rung < top + height - 4.0:
		draw_rect(Rect2(x - 1.0, rung, bars * 3.0 + 1.0, 2.0), IRON)
		rung += 22.0
	# As pontas de baixo.
	if height > 6.0:
		for index: int in bars:
			draw_rect(Rect2(x + index * 3.0, top + height - 3.0, 2.0, 3.0), RUST)
