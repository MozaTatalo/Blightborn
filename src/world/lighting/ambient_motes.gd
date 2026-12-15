class_name AmbientMotes
extends CanvasLayer
## Partículas de ambiente em pixel. O padrão: a céu aberto, cinza caindo de
## lado com o vento e uma ou outra brasa subindo; em sala fechada, poeira
## parada no ar que acende e apaga. A sala pode pedir outro tempo
## ([member RoomLayout.weather]): vaga-lumes da praga. A céu aberto, no mundo
## (fora das missões), chove nas horas de chuva do [DayCycle]: a cinza e as
## brasas somem enquanto a chuva engrossa.
## Só enfeite: não toca em nada do jogo.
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
## Vaga-lumes da praga: quantos, a cor e o clarão em volta.
const FIREFLIES := 16
const FIREFLY := Color(0.72, 0.95, 0.35)
## Chuva fina: quantos riscos, a cor, o comprimento (px) e a queda (px/s).
const RAIN_DROPS := 110
const RAIN := Color(0.62, 0.7, 0.78)
const RAIN_LENGTH := 4.0
const RAIN_FALL := Vector2(-70.0, 300.0)

## Sala a céu aberto (cinza e brasa) ou fechada (poeira).
var open_sky: bool = true
## Tempo pedido pela sala (ver [member RoomLayout.weather]).
var weather: StringName = &""
## Altura do piso de baixo no mundo (px): a chuva não passa dali para baixo
## (senão cai por cima do chão em corte).
var floor_y: float = INF

var _motes: Array[Dictionary] = []
var _painter: Node2D
var _time: float = 0.0
## Quanto chove agora (0 a 1).
var _rain: float = 0.0


func _ready() -> void:
	layer = 3
	var rng := RandomNumberGenerator.new()
	rng.seed = 7741
	for index: int in (COUNT_OPEN if open_sky else COUNT_CLOSED):
		var ember := open_sky and index % EMBER_EVERY == 0 and weather == &""
		var depth := rng.randf_range(0.6, 1.5)
		var mote := {
			"at": Vector2(rng.randf() * VIEW.x, rng.randf() * VIEW.y),
			"depth": depth,
			"phase": rng.randf() * TAU,
			"big": depth > 1.25 and not ember,
			"kind": &"ember" if ember else (&"ash" if open_sky else &"dust"),
		}
		if not open_sky:
			mote["speed"] = Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-2.5, 1.0))
		elif ember:
			mote["speed"] = Vector2(rng.randf_range(6.0, 14.0), rng.randf_range(-22.0, -10.0))
		else:
			mote["speed"] = Vector2(rng.randf_range(8.0, 20.0), rng.randf_range(7.0, 16.0)) * depth
		_motes.append(mote)
	if weather == &"fireflies":
		for index: int in FIREFLIES:
			_motes.append({
				"at": Vector2(rng.randf() * VIEW.x, rng.randf_range(0.35, 0.95) * VIEW.y),
				"depth": 1.0, "phase": rng.randf() * TAU, "big": false, "kind": &"firefly",
				"speed": Vector2(rng.randf_range(-4.0, 4.0), 0.0),
			})
	if open_sky:
		for index: int in RAIN_DROPS:
			var depth := rng.randf_range(0.7, 1.3)
			_motes.append({
				"at": Vector2(rng.randf() * VIEW.x, rng.randf() * VIEW.y),
				"depth": depth, "phase": rng.randf() * TAU, "big": false, "kind": &"rain",
				"speed": RAIN_FALL * depth,
			})
	_painter = Node2D.new()
	_painter.name = "Painter"
	_painter.draw.connect(_paint)
	add_child(_painter)


func _process(delta: float) -> void:
	_time += delta
	# Só o mundo aberto tem hora (e chuva); sem servidor é meio-dia... seco.
	_rain = DayCycle.rain(DayCycle.hour()) if open_sky and DayCycle.synced() and WorldState.mission_id == &"" else 0.0
	for mote: Dictionary in _motes:
		var phase := float(mote["phase"])
		var sway := Vector2(sin(_time * 0.9 + phase) * 5.0, 0.0)
		if mote["kind"] == &"firefly":
			# Vagueia em voltas lentas, sem rumo.
			sway = Vector2(sin(_time * 0.7 + phase) * 9.0, cos(_time * 0.53 + phase * 2.0) * 7.0)
		elif mote["kind"] == &"rain":
			sway = Vector2.ZERO
		mote["at"] = (mote["at"] as Vector2) + ((mote["speed"] as Vector2) + sway) * delta
	_painter.queue_redraw()


func _paint() -> void:
	var camera := get_viewport().get_camera_2d()
	var center := camera.get_screen_center_position() if camera else VIEW * 0.5
	var rain_index := 0
	for mote: Dictionary in _motes:
		var shifted := (mote["at"] as Vector2) - center * float(mote["depth"])
		var at := Vector2(fposmod(shifted.x, VIEW.x), fposmod(shifted.y, VIEW.y)).floor()
		var phase := float(mote["phase"])
		var kind: StringName = mote["kind"]
		var color: Color
		match kind:
			&"rain":
				rain_index += 1
				if rain_index > _rain * RAIN_DROPS:
					continue
				color = RAIN
				color.a = 0.16 + 0.12 * float(mote["depth"])
				# Risco inclinado: um pixel por linha, andando para a esquerda.
				for step: int in int(RAIN_LENGTH):
					if at.y + step + center.y - VIEW.y * 0.5 >= floor_y:
						break
					_painter.draw_rect(Rect2(at + Vector2(-floorf(step * 0.25), step), Vector2.ONE), color)
				continue
			&"firefly":
				# Acende devagar e apaga; a maior parte do tempo, apagado.
				var glow := maxf(sin(_time * 1.1 + phase * 3.0), 0.0)
				glow *= glow
				color = FIREFLY
				color.a = 0.12 * glow
				_painter.draw_rect(Rect2(at - Vector2.ONE, Vector2(3.0, 3.0)), color)
				color.a = glow
				_painter.draw_rect(Rect2(at, Vector2.ONE), color)
				continue
			&"ember":
				color = EMBER
				color.a = (0.35 + 0.65 * (0.5 + 0.5 * sin(_time * 2.6 + phase * 3.0))) * (1.0 - _rain)
			&"ash":
				color = ASH
				color.a = (0.16 + 0.26 * (0.5 + 0.5 * sin(_time * 0.8 + phase * 3.0))) * (1.0 - _rain)
			_:
				var pulse := 0.5 + 0.5 * sin(_time * 0.8 + phase * 3.0)
				color = DUST
				color.a = 0.34 * pulse * pulse
		var side := 2.0 if mote["big"] else 1.0
		_painter.draw_rect(Rect2(at, Vector2(side, side)), color)
