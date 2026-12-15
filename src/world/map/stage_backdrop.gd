class_name StageBackdrop
extends CanvasLayer
## Fundo do palco em parallax: céu fixo, cidade morta ao longe e bosque seco
## mais perto. Cada faixa anda uma fração do que a câmera anda.
##
## A [member vista] escolhe as faixas (ver [member RoomLayout.vista]): fora
## dos muros o castelo surge ao leste conforme se anda; no alto da muralha a
## vila fica lá embaixo e o castelo ao fundo. Um marco ([code]anchor[/code])
## não repete: fica no meio da tela quando a câmera está no x dado. O castelo
## cresce conforme se chega perto: pequeno na estrada, maior da muralha.
##
## Fica numa camada própria, atrás do mundo: não recebe a escuridão nem as
## luzes da cena (as cores já vêm prontas da arte).

const STAGE := "res://assets/stage/"
## Linha do horizonte dentro de sky.png (px a partir do topo).
const SKY_HORIZON := 222.0
## Abaixo do horizonte, atrás do chão, é só escuro.
const VOID := Color(0.02, 0.016, 0.027)

## Faixas de cada vista, da mais distante para a mais próxima: arquivo,
## fração do movimento da câmera e quanto o pé da faixa fica abaixo do
## horizonte (px). [code]anchor[/code]: marco que não repete, no x da sala
## dado em fração da largura (1.0 = ponta leste).
const VISTAS: Dictionary[StringName, Array] = {
	&"road": [
		{"file": "far.png", "scroll": 0.08, "sink": 0.0},
		{"file": "mid.png", "scroll": 0.3, "sink": 6.0},
	],
	&"approach": [
		{"file": "far.png", "scroll": 0.08, "sink": 0.0},
		{"file": "castle_small.png", "scroll": 0.22, "sink": 8.0, "anchor": 1.0},
		{"file": "mid.png", "scroll": 0.3, "sink": 6.0},
	],
	&"high": [
		{"file": "castle_far.png", "scroll": 0.12, "sink": 30.0, "anchor": 0.5},
		{"file": "village.png", "scroll": 0.3, "sink": 150.0},
	],
	# Posto avançado, do lado de fora: pelos arcos, só o castelo além da
	# muralha (a vila fica escondida atrás dela).
	&"outpost": [
		{"file": "far.png", "scroll": 0.08, "sink": 0.0},
		{"file": "castle_far.png", "scroll": 0.12, "sink": 30.0, "anchor": 0.5},
	],
	# Ao pé do portão: o mesmo castelo, enorme, cortado pela borda da tela.
	&"gate": [
		{"file": "castle_near.png", "scroll": 0.1, "sink": 190.0, "anchor": 0.5},
	],
}

## A vila muda com a praga da região, por cima da MESMA arte: Tomada, uma
## névoa doente cobre os telhados; Disputada, a névoa rala e os primeiros
## estandartes dos saqueadores; Contida, sem névoa e estandarte por toda
## parte (até na torre). A vila não se salva: muda só quem manda nela.
const VILLAGE := "village.png"
## Onde se finca cada estandarte (x na arte da vila), na ordem em que
## aparecem; Disputada mostra os [constant BANNERS_CONTESTED] primeiros.
const BANNER_SPOTS: Array[int] = [135, 505, 755, 298, 38, 665, 216, 582, 400]
const BANNERS_CONTESTED := 3
## Névoa da praga: cor e quanto cobre na Disputada e na Tomada.
const MIASMA := Color(0.36, 0.44, 0.3)
const MIASMA_COVER: Array[float] = [0.0, 0.25, 0.45]

## Qual vista e onde fica o horizonte (ver [RoomLayout]).
var vista: StringName = &"road"
var horizon_lift: float = 0.0
## Largura da sala, para pôr os marcos.
var room_width: float = 640.0
## Faixa da praga da região (0 Contida, 1 Disputada, 2 Tomada; ver
## [code]WorldState.plague_band[/code]). Quem atualiza é o [DayTint];
## negativa = nada por cima da vila (missões).
var plague_band: int = -1

## Céu da hora do mundo, pintado por cima do céu noturno da arte: cor no
## alto, cor no horizonte e o quanto cobrem (0 = só a arte). Ver [DayTint].
var sky_top: Color = Color.BLACK
var sky_low: Color = Color.BLACK
var sky_cover: float = 0.0

## Hora do mundo (0 a 24) que põe o sol e a lua no céu; negativa = sem
## astros (missões fechadas: a lua fica parada no alto, como na arte).
var orbs_hour: float = -1.0

## Arco dos astros na tela: meia largura e altura (px) acima do horizonte.
const ORBIT := Vector2(270.0, 208.0)
## Até onde (px do topo da tela) vai o selo da praga: os astros passam abaixo.
const SEAL_CLEAR := 50.0
## Onde a lua fica quando o céu não tem hora.
const STILL_MOON := Vector2(452.0, -158.0)
## Cor do sol quando roça o horizonte.
const LOW_SUN := Color(1.0, 0.62, 0.36)
## Cor dos raios de luz da lua e do sol.
const MOON_LIGHT := Color(0.72, 0.82, 0.7)
const SUN_LIGHT := Color(1.0, 0.9, 0.7)

## Faixas em que o céu da hora é pintado (degraus, como na arte).
const SKY_BANDS := 14

var _painter: Node2D
var _sky: Texture2D
## Corvos que cruzam o céu de vez em quando: intervalo entre bandos (s),
## velocidade (px/s) e a cor (silhueta).
const CROW_GAP := Vector2(14.0, 40.0)
const CROW_SPEED := Vector2(38.0, 60.0)
const CROW := Color(0.05, 0.055, 0.07)
## Os dois quadros do bater de asas, em pixels (x, y) a partir do corpo.
const CROW_UP: Array[Vector2i] = [Vector2i(-3, -2), Vector2i(-2, -1), Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, -1), Vector2i(3, -2), Vector2i(0, 1)]
const CROW_DOWN: Array[Vector2i] = [Vector2i(-3, 1), Vector2i(-2, 0), Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 1), Vector2i(0, 1)]

var _crows: Array[Dictionary] = []
var _crow_wait: float = 6.0
var _rng := RandomNumberGenerator.new()
var _strips: Array = []
var _textures: Array[Texture2D] = []
var _floor_sink: float = 6.0
var _moon: Texture2D
var _sun: Texture2D
var _banner: Texture2D
var _miasma: Texture2D
## Linha do telhado em cada estandarte (px do alto da arte da vila).
var _banner_roofs: Array[int] = []
var _time: float = 0.0
var _clouds: Texture2D
var _mist: Texture2D

## Nuvens: duas faixas da mesma arte, a de trás mais lenta e mais apagada.
## Cada uma: quanto anda com a câmera, deriva (px/s), altura acima do
## horizonte (px do pé da faixa) e opacidade.
const CLOUD_LAYERS: Array[Dictionary] = [
	{"scroll": 0.02, "drift": 1.6, "lift": 96.0, "alpha": 0.3, "shift": 210.0},
	{"scroll": 0.04, "drift": 3.2, "lift": 44.0, "alpha": 0.5, "shift": 0.0},
]
## Bruma do horizonte (perspectiva do ar): altura (px), degraus e opacidade
## máxima, atrás e na frente da faixa mais próxima.
const HAZE_HEIGHT := 84.0
const HAZE_STEPS := 6
const HAZE_BACK := 0.5
const HAZE_FRONT := 0.26
## Cor da bruma quando o céu não tem hora (missões).
const HAZE_STILL := Color(0.2, 0.27, 0.27)
## Névoa baixa que corre entre as faixas do fundo (a mesma arte da névoa da
## praga, na cor do ar): deriva (px/s), quanto anda com a câmera, quanto o
## pé fica abaixo do horizonte e opacidade. A 1ª passa atrás da última
## faixa, a 2ª na frente dela.
const MIST_LAYERS: Array[Dictionary] = [
	{"drift": 4.0, "scroll": 0.16, "sink": 18.0, "alpha": 0.34},
	{"drift": -6.0, "scroll": 0.38, "sink": 34.0, "alpha": 0.26},
]
## Raios de luz do astro que está no céu: quantos, abertura de cada um
## (rad), comprimento (px) e opacidade. Balançam devagar.
const RAY_ANGLES: Array[float] = [-0.62, -0.3, -0.04, 0.24, 0.55]
const RAY_WIDTH := 0.085
const RAY_LENGTH := 330.0
const RAY_ALPHA := 0.12

## Onde está o astro visível (tela) e a cor da luz dele; INF = nenhum.
var _orb_at: Vector2 = Vector2.INF
var _orb_light: Color = Color.WHITE


func _ready() -> void:
	layer = -10
	_clouds = load(STAGE + "clouds.png") as Texture2D
	_mist = load(STAGE + "miasma.png") as Texture2D
	_sky = load(STAGE + "sky.png") as Texture2D
	_moon = load(STAGE + "moon.png") as Texture2D
	_sun = load(STAGE + "sun.png") as Texture2D
	_strips = VISTAS.get(vista, VISTAS[&"road"])
	for strip: Dictionary in _strips:
		var texture := load(STAGE + str(strip["file"])) as Texture2D
		_textures.append(texture)
		_floor_sink = maxf(_floor_sink, float(strip["sink"]))
		if str(strip["file"]) == VILLAGE:
			_find_roofs(texture)
	_painter = Node2D.new()
	_painter.name = "Painter"
	_painter.draw.connect(_paint)
	add_child(_painter)


## O alto do telhado em cada ponto de estandarte: a 1ª linha opaca da arte.
func _find_roofs(village: Texture2D) -> void:
	_banner = load(STAGE + "raider_banner.png") as Texture2D
	_miasma = load(STAGE + "miasma.png") as Texture2D
	var image := village.get_image()
	for spot: int in BANNER_SPOTS:
		var roof := 0
		while roof < image.get_height() - 1 and image.get_pixel(spot, roof).a < 0.5:
			roof += 1
		_banner_roofs.append(roof)


func _process(delta: float) -> void:
	_time += delta
	_fly_crows(delta)
	_painter.queue_redraw()


## Solta um bando pequeno (1 a 3) de tempos em tempos, de um lado da tela ao
## outro, no alto do céu; o bando some ao sair da tela.
func _fly_crows(delta: float) -> void:
	var width := get_viewport().get_visible_rect().size.x
	for crow: Dictionary in _crows:
		crow["x"] = float(crow["x"]) + float(crow["speed"]) * delta
		crow["t"] = float(crow["t"]) + delta
	_crows = _crows.filter(func(crow: Dictionary) -> bool: return float(crow["x"]) > -40.0 and float(crow["x"]) < width + 40.0)
	_crow_wait -= delta
	if _crow_wait > 0.0:
		return
	_crow_wait = _rng.randf_range(CROW_GAP.x, CROW_GAP.y)
	var leftward := _rng.randf() < 0.5
	var speed := _rng.randf_range(CROW_SPEED.x, CROW_SPEED.y) * (-1.0 if leftward else 1.0)
	var height := _rng.randf_range(0.12, 0.38)
	for index: int in _rng.randi_range(1, 3):
		_crows.append({
			"x": (width + 20.0 if leftward else -20.0) - signf(speed) * index * _rng.randf_range(10.0, 18.0),
			"y": height + index * _rng.randf_range(-0.02, 0.03),
			"speed": speed * _rng.randf_range(0.95, 1.05),
			"t": _rng.randf() * 0.4,
		})


func _paint() -> void:
	var viewport := get_viewport()
	var camera := viewport.get_camera_2d()
	var size := viewport.get_visible_rect().size
	var center := camera.get_screen_center_position() if camera else size * 0.5
	# Onde o y = 0 do mundo (o chão) cai na tela.
	var horizon := roundf(size.y * 0.5 - center.y - horizon_lift)
	_painter.draw_rect(Rect2(Vector2.ZERO, size), VOID)
	_painter.draw_texture(_sky, Vector2(0.0, horizon - SKY_HORIZON))
	if sky_cover > 0.0:
		# Do alto da tela ao horizonte, em degraus; o que fica acima da arte
		# leva a cor do alto.
		var sky_start := minf(horizon - SKY_HORIZON, 0.0)
		var band := (horizon + 6.0 - sky_start) / SKY_BANDS
		for index: int in SKY_BANDS:
			var color := sky_top.lerp(sky_low, pow(float(index) / (SKY_BANDS - 1), 1.6))
			color.a = sky_cover
			var from := floorf(sky_start + band * index)
			_painter.draw_rect(Rect2(0.0, from, size.x, floorf(sky_start + band * (index + 1)) - from), color)
	_paint_orbs(size.x, horizon)
	_paint_clouds(size.x, horizon, center.x)
	_paint_rays()
	_paint_crows(size)
	for index: int in _strips.size():
		# A bruma entra antes da última faixa (apaga o que está longe) e de
		# novo depois dela, mais rala (assenta o pé da faixa no ar).
		if index == _strips.size() - 1:
			_paint_haze(size.x, horizon, HAZE_BACK)
			_paint_mist(MIST_LAYERS[0], size.x, horizon, center.x)
		var strip: Dictionary = _strips[index]
		var texture := _textures[index]
		var width := float(texture.get_width())
		var y := horizon + float(strip["sink"]) - texture.get_height()
		var scroll := float(strip["scroll"])
		if strip.has("anchor"):
			var anchor := room_width * float(strip["anchor"])
			var x0 := roundf(size.x * 0.5 - width * 0.5 + (anchor - center.x) * scroll)
			_painter.draw_texture(texture, Vector2(x0, y))
			continue
		var x := -fposmod(roundf(center.x * scroll), width)
		while x < size.x:
			_painter.draw_texture(texture, Vector2(x, y))
			if str(strip["file"]) == VILLAGE:
				_paint_village_plague(Vector2(x, y), texture.get_height())
			x += width
	_paint_haze(size.x, horizon, HAZE_FRONT)
	_paint_mist(MIST_LAYERS[1], size.x, horizon, center.x)
	_painter.draw_rect(Rect2(0.0, horizon + _floor_sink, size.x, size.y), VOID)


## Cor do ar ao longe: a do horizonte da hora, ou a parada das missões.
func _air() -> Color:
	return sky_low.lerp(HAZE_STILL, 1.0 - sky_cover) if sky_cover > 0.0 else HAZE_STILL


## Nuvens tingidas pelo céu da hora, correndo devagar para a direita.
func _paint_clouds(width: float, horizon: float, camera_x: float) -> void:
	var air := _air()
	# Mais claras que o ar de dia, quase só sombra à noite.
	var tone := air.lerp(Color.WHITE, 0.3 * sky_cover)
	var period := float(_clouds.get_width())
	for cloud: Dictionary in CLOUD_LAYERS:
		tone.a = float(cloud["alpha"])
		var y := roundf(horizon - float(cloud["lift"]) - _clouds.get_height())
		var x := -fposmod(roundf(camera_x * float(cloud["scroll"]) - _time * float(cloud["drift"]) + float(cloud["shift"])), period)
		while x < width:
			_painter.draw_texture(_clouds, Vector2(x, y), tone)
			x += period


## Uma faixa de névoa baixa correndo, na cor do ar.
func _paint_mist(mist: Dictionary, width: float, horizon: float, camera_x: float) -> void:
	if _mist == null:
		return
	var tone := _air().lerp(Color.WHITE, 0.12)
	tone.a = float(mist["alpha"])
	var period := float(_mist.get_width())
	var y := roundf(horizon + minf(float(mist["sink"]), _floor_sink) - _mist.get_height())
	var x := -fposmod(roundf(camera_x * float(mist["scroll"]) - _time * float(mist["drift"])), period)
	while x < width:
		_painter.draw_texture(_mist, Vector2(x, y), tone)
		x += period


## Raios de luz descendo do astro, em leque; as faixas do fundo os recortam.
func _paint_rays() -> void:
	if _orb_at == Vector2.INF:
		return
	for index: int in RAY_ANGLES.size():
		var sway := sin(_time * 0.21 + index * 1.7) * 0.035
		var angle := PI * 0.5 + RAY_ANGLES[index] + sway
		var wide := RAY_WIDTH * (0.7 + 0.6 * absf(sin(index * 2.3)))
		var color := _orb_light
		color.a = RAY_ALPHA * (0.6 + 0.4 * sin(_time * 0.33 + index * 2.1))
		var near := Vector2.from_angle(angle) * 14.0
		_painter.draw_colored_polygon(PackedVector2Array([
			(_orb_at + near).round(),
			(_orb_at + Vector2.from_angle(angle - wide) * RAY_LENGTH).round(),
			(_orb_at + Vector2.from_angle(angle + wide) * RAY_LENGTH).round(),
		]), color)


## Bruma em degraus subindo do horizonte, na cor do ar.
func _paint_haze(width: float, horizon: float, strength: float) -> void:
	var air := _air()
	var step := HAZE_HEIGHT / HAZE_STEPS
	for index: int in HAZE_STEPS:
		air.a = strength * pow(1.0 - float(index) / HAZE_STEPS, 1.5)
		_painter.draw_rect(Rect2(0.0, roundf(horizon + _floor_sink - step * (index + 1)), width, ceilf(step)), air)


## O que a praga fez da vila, por cima de uma cópia da arte em [param at].
func _paint_village_plague(at: Vector2, height: float) -> void:
	if plague_band < 0 or _banner == null:
		return
	var band := clampi(plague_band, 0, 2)
	var count := 0 if band == 2 else (BANNERS_CONTESTED if band == 1 else BANNER_SPOTS.size())
	for index: int in count:
		var foot := at + Vector2(BANNER_SPOTS[index] - floorf(_banner.get_width() * 0.5), _banner_roofs[index] + 2)
		_painter.draw_texture(_banner, foot - Vector2(0.0, _banner.get_height()))
	var cover := MIASMA_COVER[band]
	if cover <= 0.0:
		return
	# Duas camadas da mesma névoa correndo devagar em sentidos opostos,
	# do chão aos telhados (dão a volta na arte, que repete).
	var y := at.y + height - 40.0 - _miasma.get_height()
	for layer: int in 2:
		var color := MIASMA
		color.a = cover * (1.0 if layer == 0 else 0.6)
		var speed := 3.0 if layer == 0 else -2.0
		var shift := roundf(fposmod(_time * speed + layer * 333.0, 800.0))
		_painter.draw_texture(_miasma, Vector2(at.x + shift - 800.0, y), color)
		_painter.draw_texture(_miasma, Vector2(at.x + shift, y), color)


## O sol e a lua: cada um nasce à esquerda, sobe em arco e se põe à direita,
## sempre em lados opostos (o sol das 6h às 18h, a lua das 18h às 6h). Quem
## está abaixo do horizonte some atrás da cidade morta e do chão.
func _paint_orbs(width: float, horizon: float) -> void:
	_orb_at = Vector2.INF
	if orbs_hour < 0.0:
		_orb_at = Vector2(STILL_MOON.x, horizon + STILL_MOON.y)
		_orb_light = MOON_LIGHT
		_painter.draw_texture(_moon, _orb_at - _moon.get_size() * 0.5)
		return
	var angle := (orbs_hour - 6.0) / 12.0 * PI
	var center := Vector2(width * 0.5, horizon)
	# O arco nunca sobe até o selo da praga (topo da tela, no meio): com o
	# horizonte alto na tela, ele fica mais baixo em vez de passar por trás.
	var sun_swing := Vector2(-cos(angle) * ORBIT.x, -sin(angle) * _orbit_height(horizon, _sun))
	var moon_swing := Vector2(-cos(angle) * ORBIT.x, -sin(angle) * _orbit_height(horizon, _moon))
	if sun_swing.y < 30.0:
		# Perto do horizonte o sol avermelha.
		var tone := LOW_SUN.lerp(Color.WHITE, smoothstep(0.0, 0.55, sin(angle)))
		_painter.draw_texture(_sun, (center + sun_swing - _sun.get_size() * 0.5).round(), tone)
		if sun_swing.y < -20.0:
			_orb_at = center + sun_swing
			_orb_light = tone.lerp(SUN_LIGHT, 0.5)
	if moon_swing.y > -30.0:
		_painter.draw_texture(_moon, (center - moon_swing - _moon.get_size() * 0.5).round())
		if moon_swing.y > 20.0:
			_orb_at = center - moon_swing
			_orb_light = MOON_LIGHT


## Altura do arco para [param orb] sem encostar no selo da praga.
func _orbit_height(horizon: float, orb: Texture2D) -> float:
	return clampf(horizon - SEAL_CLEAR - orb.get_size().y * 0.5, 40.0, ORBIT.y)


func _paint_crows(size: Vector2) -> void:
	for crow: Dictionary in _crows:
		var body := Vector2(roundf(float(crow["x"])), roundf(float(crow["y"]) * size.y))
		var shape := CROW_UP if fmod(float(crow["t"]), 0.36) < 0.18 else CROW_DOWN
		for pixel: Vector2i in shape:
			_painter.draw_rect(Rect2(body + Vector2(pixel), Vector2.ONE), CROW)
