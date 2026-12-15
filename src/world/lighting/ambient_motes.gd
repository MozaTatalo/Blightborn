class_name AmbientMotes
extends CanvasLayer
## Partículas de ambiente em pixel: a céu aberto, cinza caindo de lado com o
## vento e uma ou outra brasa subindo; em sala fechada, poeira parada no ar
## que acende e apaga. Só enfeite: não toca em nada do jogo.
##
## Ficam presas ao mundo (não à tela): ao andar, a câmera passa por elas, e
## as mais "perto" passam mais depressa. Quem cria é a [Atmosphere].

const VIEW := Vector2(640.0, 360.0)
## Quantas partículas, a céu aberto e em sala fechada.
const COUNT_OPEN := 70
const COUNT_CLOSED := 46
const ASH := Color(0.74, 0.76, 0.72)
const EMBER := Color(1.0, 0.56, 0.2)
const DUST := Color(0.86, 0.8, 0.64)
## De cada quantas partículas a céu aberto uma é brasa.
const EMBER_EVERY := 9

## Sala a céu aberto (cinza e brasa) ou fechada (poeira).
var open_sky: bool = true

var _motes: Array[Dictionary] = []
var _painter: Node2D
var _time: float = 0.0


func _ready() -> void:
	layer = 3
	var rng := RandomNumberGenerator.new()
	rng.seed = 7741
	for index: int in (COUNT_OPEN if open_sky else COUNT_CLOSED):
		var ember := open_sky and index % EMBER_EVERY == 0
		var depth := rng.randf_range(0.6, 1.5)
		var mote := {
			"at": Vector2(rng.randf() * VIEW.x, rng.randf() * VIEW.y),
			"depth": depth,
			"phase": rng.randf() * TAU,
			"big": depth > 1.25 and not ember,
			"ember": ember,
		}
		if not open_sky:
			mote["speed"] = Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-2.5, 1.0))
		elif ember:
			mote["speed"] = Vector2(rng.randf_range(6.0, 14.0), rng.randf_range(-22.0, -10.0))
		else:
			mote["speed"] = Vector2(rng.randf_range(8.0, 20.0), rng.randf_range(7.0, 16.0)) * depth
		_motes.append(mote)
	_painter = Node2D.new()
	_painter.name = "Painter"
	_painter.draw.connect(_paint)
	add_child(_painter)


func _process(delta: float) -> void:
	_time += delta
	for mote: Dictionary in _motes:
		var sway := Vector2(sin(_time * 0.9 + float(mote["phase"])) * 5.0, 0.0)
		mote["at"] = (mote["at"] as Vector2) + ((mote["speed"] as Vector2) + sway) * delta
	_painter.queue_redraw()


func _paint() -> void:
	var camera := get_viewport().get_camera_2d()
	var center := camera.get_screen_center_position() if camera else VIEW * 0.5
	for mote: Dictionary in _motes:
		var shifted := (mote["at"] as Vector2) - center * float(mote["depth"])
		var at := Vector2(fposmod(shifted.x, VIEW.x), fposmod(shifted.y, VIEW.y)).floor()
		var pulse := 0.5 + 0.5 * sin(_time * (2.6 if mote["ember"] else 0.8) + float(mote["phase"]) * 3.0)
		var color: Color
		if mote["ember"]:
			color = EMBER
			color.a = 0.35 + 0.65 * pulse
		elif open_sky:
			color = ASH
			color.a = 0.16 + 0.26 * pulse
		else:
			color = DUST
			color.a = 0.34 * pulse * pulse
		var side := 2.0 if mote["big"] else 1.0
		_painter.draw_rect(Rect2(at, Vector2(side, side)), color)
