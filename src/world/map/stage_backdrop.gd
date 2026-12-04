class_name StageBackdrop
extends CanvasLayer
## Fundo do palco em parallax: céu fixo, cidade morta ao longe e bosque seco
## mais perto. Cada faixa anda uma fração do que a câmera anda.
##
## Fica numa camada própria, atrás do mundo: não recebe a escuridão nem as
## luzes da cena (as cores já vêm prontas da arte).

const STAGE := "res://assets/stage/"
## Linha do horizonte dentro de sky.png (px a partir do topo).
const SKY_HORIZON := 222.0
## Abaixo do horizonte, atrás do chão, é só escuro.
const VOID := Color(0.02, 0.016, 0.027)

## Faixas, da mais distante para a mais próxima: arquivo, fração do
## movimento da câmera e quanto o pé da faixa fica abaixo do horizonte (px).
const STRIPS: Array[Dictionary] = [
	{"file": "far.png", "scroll": 0.08, "sink": 0.0},
	{"file": "mid.png", "scroll": 0.3, "sink": 6.0},
]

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
## Onde a lua fica quando o céu não tem hora.
const STILL_MOON := Vector2(452.0, -158.0)
## Cor do sol quando roça o horizonte.
const LOW_SUN := Color(1.0, 0.62, 0.36)

## Faixas em que o céu da hora é pintado (degraus, como na arte).
const SKY_BANDS := 14

var _painter: Node2D
var _sky: Texture2D
var _textures: Array[Texture2D] = []
var _moon: Texture2D
var _sun: Texture2D


func _ready() -> void:
	layer = -10
	_sky = load(STAGE + "sky.png") as Texture2D
	_moon = load(STAGE + "moon.png") as Texture2D
	_sun = load(STAGE + "sun.png") as Texture2D
	for strip: Dictionary in STRIPS:
		_textures.append(load(STAGE + str(strip["file"])) as Texture2D)
	_painter = Node2D.new()
	_painter.name = "Painter"
	_painter.draw.connect(_paint)
	add_child(_painter)


func _process(_delta: float) -> void:
	_painter.queue_redraw()


func _paint() -> void:
	var viewport := get_viewport()
	var camera := viewport.get_camera_2d()
	var size := viewport.get_visible_rect().size
	var center := camera.get_screen_center_position() if camera else size * 0.5
	# Onde o y = 0 do mundo (o chão) cai na tela.
	var horizon := roundf(size.y * 0.5 - center.y)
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
	for index: int in STRIPS.size():
		var texture := _textures[index]
		var width := float(texture.get_width())
		var y := horizon + float(STRIPS[index]["sink"]) - texture.get_height()
		var x := -fposmod(roundf(center.x * float(STRIPS[index]["scroll"])), width)
		while x < size.x:
			_painter.draw_texture(texture, Vector2(x, y))
			x += width
	_painter.draw_rect(Rect2(0.0, horizon + 6.0, size.x, size.y), VOID)


## O sol e a lua: cada um nasce à esquerda, sobe em arco e se põe à direita,
## sempre em lados opostos (o sol das 6h às 18h, a lua das 18h às 6h). Quem
## está abaixo do horizonte some atrás da cidade morta e do chão.
func _paint_orbs(width: float, horizon: float) -> void:
	if orbs_hour < 0.0:
		_painter.draw_texture(_moon, Vector2(STILL_MOON.x, horizon + STILL_MOON.y) - _moon.get_size() * 0.5)
		return
	var angle := (orbs_hour - 6.0) / 12.0 * PI
	var swing := Vector2(-cos(angle) * ORBIT.x, -sin(angle) * ORBIT.y)
	var center := Vector2(width * 0.5, horizon)
	if swing.y < 30.0:
		# Perto do horizonte o sol avermelha.
		var tone := LOW_SUN.lerp(Color.WHITE, smoothstep(0.0, 0.55, sin(angle)))
		_painter.draw_texture(_sun, (center + swing - _sun.get_size() * 0.5).round(), tone)
	if swing.y > -30.0:
		_painter.draw_texture(_moon, (center - swing - _moon.get_size() * 0.5).round())
