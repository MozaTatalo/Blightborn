class_name RefugeSurvivor
extends SheetVisual
## Sobrevivente de fundo do Refúgio: anda devagar de um lado para o outro do
## seu trecho e para um tempo em cada ponto. Só enfeite do cliente: não tem
## colisão, não fala e não passa pela rede.

## Trecho em que anda, em x do mundo (min, max). Trecho de largura zero =
## fica parado no lugar, só respirando.
var span: Vector2 = Vector2.ZERO
## Velocidade de caminhada (px/s): gente cansada, bem abaixo do herói.
var speed: float = 22.0
## Para que lado olha quando está parado num trecho de largura zero.
var rest_facing: Vector2 = Vector2.LEFT

var _time: float = 0.0
var _target: float = 0.0
var _wait: float = 0.0
var _facing: Vector2


func _ready() -> void:
	super()
	_time = randf() * 4.0
	_facing = rest_facing
	_target = global_position.x
	_wait = randf_range(0.5, 4.0)


func _process(delta: float) -> void:
	super(delta)
	_time += delta
	var walking := false
	if span.y - span.x > 1.0:
		if _wait > 0.0:
			_wait -= delta
			if _wait <= 0.0:
				_target = randf_range(span.x, span.y)
		else:
			var step := _target - global_position.x
			if absf(step) < 1.0:
				_wait = randf_range(2.5, 8.0)
			else:
				_facing = Vector2(signf(step), 0.0)
				global_position.x += signf(step) * minf(absf(step), speed * delta)
				walking = true
	var animation := &"move" if walking else &"idle"
	show_frame(animation, sheet.frame_at(animation, _time), _facing)


## Cria um sobrevivente com a folha [param who] (assets/sprites/npcs/survivor_<who>).
static func make(who: StringName, at: Vector2, walk_span: Vector2, facing: Vector2 = Vector2.LEFT) -> RefugeSurvivor:
	var survivor := RefugeSurvivor.new()
	survivor.name = "Survivor_%s" % who
	survivor.sheet_path = "res://assets/sprites/npcs/survivor_%s" % who
	survivor.position = at
	survivor.span = walk_span
	survivor.rest_facing = facing
	return survivor
