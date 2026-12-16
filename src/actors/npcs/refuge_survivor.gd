class_name RefugeSurvivor
extends SheetVisual
## Sobrevivente de fundo do Refúgio: anda devagar de um lado para o outro do
## seu trecho e para um tempo em cada ponto. Só enfeite do cliente: não tem
## colisão e não passa pela rede. Quem lhe dá voz é o [RefugeMurmur].

## Trecho em que anda, em x do mundo (min, max). Trecho de largura zero =
## fica parado no lugar, só respirando.
var span: Vector2 = Vector2.ZERO
## Quem é (lavadeira, velho...): escolhe os ecos dele em [RefugeTalk].
var who: StringName = &""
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


## Para de andar por [param seconds] e vira para [param toward_x] (quem fala
## olha para quem ouve).
func stop_and_face(seconds: float, toward_x: float) -> void:
	_wait = maxf(_wait, seconds)
	_target = global_position.x
	if absf(toward_x - global_position.x) > 2.0:
		_facing = Vector2(signf(toward_x - global_position.x), 0.0)


## Quem ainda não tem folha própria usa a de outro (provisório: o Italo faz
## o definitivo).
const SHEETS := {
	&"prisoner": &"peasant",
	&"prisoner_freed": &"peasant",
}


## Cria um sobrevivente com a folha [param who] (assets/sprites/npcs/survivor_<who>).
static func make(who: StringName, at: Vector2, walk_span: Vector2, facing: Vector2 = Vector2.LEFT) -> RefugeSurvivor:
	var survivor := RefugeSurvivor.new()
	survivor.name = "Survivor_%s" % who
	survivor.who = who
	survivor.sheet_path = "res://assets/sprites/npcs/survivor_%s" % SHEETS.get(who, who)
	survivor.position = at
	survivor.span = walk_span
	survivor.rest_facing = facing
	return survivor
