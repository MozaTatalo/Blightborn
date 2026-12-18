class_name FlameSheets
extends RefCounted
## As folhas de chama que tremulam (Pira, chão ardendo, inimigo queimando,
## labaredas da carga), nos dois estilos de efeito (ver [ElementPalette]):
##
## - pixel: tools/art/gen_fx.py (fire_small, fire_mid, fire_tall, fire_pillar
##   e as versões _gold do F despertado);
## - liso: tools/art/gen_smooth_fx.py (smooth_flame_0 a 3), desenho em cinza
##   3x maior, pintado pela rampa do elemento (o dourado vem do [code]hot[/code]
##   do material, não de outra folha).
##
## Os dois têm o MESMO tamanho no jogo por degrau, então quem desenha só
## troca a folha: a chama ocupa o mesmo lugar nos dois estilos.

const FRAMES := 8
## Quanto a folha lisa é maior que o tamanho no jogo.
const SMOOTH_SCALE := 3.0

const PIXEL: Array[Texture2D] = [
	preload("res://assets/vfx/fire_small.png"),
	preload("res://assets/vfx/fire_mid.png"),
	preload("res://assets/vfx/fire_tall.png"),
	preload("res://assets/vfx/fire_pillar.png"),
]
const GOLD: Array[Texture2D] = [
	preload("res://assets/vfx/fire_small_gold.png"),
	preload("res://assets/vfx/fire_mid_gold.png"),
	preload("res://assets/vfx/fire_tall_gold.png"),
	preload("res://assets/vfx/fire_pillar_gold.png"),
]
const SMOOTH: Array[Texture2D] = [
	preload("res://assets/vfx/smooth/smooth_flame_0.png"),
	preload("res://assets/vfx/smooth/smooth_flame_1.png"),
	preload("res://assets/vfx/smooth/smooth_flame_2.png"),
	preload("res://assets/vfx/smooth/smooth_flame_3.png"),
]


## Tamanho (px do jogo) de um quadro do degrau [param tier].
static func cell(tier: int) -> Vector2:
	var sheet := PIXEL[clampi(tier, 0, PIXEL.size() - 1)]
	return Vector2(sheet.get_width() / float(FRAMES), sheet.get_height())


## Desenha em [param canvas] o quadro [param frame] da chama do degrau
## [param tier] com a base (meio de baixo) em [param base].
## [param smooth]: folha lisa; senão a de pixel ([param gold] = a dourada).
## [param fit] > 0 (só liso): estica a chama até essa altura (px), para ela
## crescer e baixar sem pular de degrau. Pixel nunca estica.
static func draw(canvas: CanvasItem, tier: int, base: Vector2, frame: int, flip: bool = false,
		tint: Color = Color.WHITE, smooth: bool = false, gold: bool = false, fit: float = 0.0) -> void:
	tier = clampi(tier, 0, PIXEL.size() - 1)
	var size := cell(tier)
	var source := size
	if smooth and fit > 0.0:
		size *= fit / size.y
	var corner := base - Vector2(size.x * 0.5, size.y)
	if not smooth:
		corner = corner.round()
	var rect := Rect2(corner, size)
	if flip:
		rect = Rect2(corner.x + size.x, corner.y, -size.x, size.y)
	frame = posmod(frame, FRAMES)
	if smooth:
		var big := source * SMOOTH_SCALE
		canvas.draw_texture_rect_region(SMOOTH[tier], rect, Rect2(frame * big.x, 0, big.x, big.y), tint)
	else:
		var sheet := (GOLD if gold else PIXEL)[tier]
		canvas.draw_texture_rect_region(sheet, rect, Rect2(frame * size.x, 0, size.x, size.y), tint)


## Ponto fofo (branco no meio, some na borda): brasa, fumaça e fagulha lisas.
static func soft_dot() -> GradientTexture2D:
	if _dot == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1, 1, 1, 1))
		gradient.set_color(1, Color(0, 0, 0, 0))
		gradient.add_point(0.35, Color(0.7, 0.7, 0.7, 0.75))
		_dot = GradientTexture2D.new()
		_dot.gradient = gradient
		_dot.width = 32
		_dot.height = 32
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
	return _dot


## Desenha um ponto fofo de raio [param radius] em [param at].
static func dot(canvas: CanvasItem, at: Vector2, radius: float, tint: Color) -> void:
	canvas.draw_texture_rect(soft_dot(), Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, tint)


## Risco fofo de [param from] a [param to] (rastro de fagulha, risco de luz).
## Não mexe na transformação de quem desenha (o espelho do lado continua).
static func streak(canvas: CanvasItem, from: Vector2, to: Vector2, width: float, tint: Color) -> void:
	var along := to - from
	var length := along.length()
	if length < 0.01:
		dot(canvas, from, width * 0.5, tint)
		return
	var t := along / length
	var n := Vector2(-t.y, t.x) * width * 0.5
	var head := t * width * 0.5
	var points := PackedVector2Array([from - head - n, to + head - n, to + head + n, from - head + n])
	var uvs := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	canvas.draw_primitive(points, PackedColorArray([tint, tint, tint, tint]), uvs, soft_dot())


static var _dot: GradientTexture2D
