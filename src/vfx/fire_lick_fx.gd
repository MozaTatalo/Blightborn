class_name FireLickFx
extends SkillFx
## Fogo que fica queimando depois do golpe: labaredas pequenas presas em
## pontos (no chão onde a habilidade passou, ou no caminho de um corte em
## chamas), tremulando quadro a quadro, que baixam, viram fumaça e apagam.
##
## É o que faz o fogo do Aurélio parecer que QUEIMA, não só que brilha: o
## golpe passa e o lugar continua ardendo por um tempo. Desenhado ATRÁS dos
## atores (ver [method Vfx.fire_lick]), então herói e inimigo continuam
## legíveis por cima. Usa as mesmas folhas de chama da Pira (fire_small e
## fire_mid, tools/art/gen_fx.py): o pixel nunca muda de tamanho.

## Chamas pequenas (degrau 0) e médias (1) de [FlameSheets], pixel ou lisas.
const FRAMES := FlameSheets.FRAMES
const FPS := 13.0
const SMOKE := Color(0.13, 0.11, 0.10)
const SOOT := Color(0.09, 0.07, 0.06, 0.55)

## Pontos (relativos ao nó, olhando para a direita) onde a chama pega.
var points: PackedVector2Array = PackedVector2Array()
## Chamas maiores (fire_mid) nos pontos de altura alta; 0 = só pequenas.
var big: float = 0.0
## Fração da duração em que as chamas ainda nascem (efeito de espalhar).
var catch: float = 0.18
## Segundos parado, sem desenhar, antes de acender (ex.: no estouro).
var delay: float = 0.0
## Deixa uma mancha de fuligem no chão em cada ponto que está no chão.
var scorch: bool = false


func _init() -> void:
	duration = 1.6
	light_energy = 0.9
	light_color = PyreFx.FLAME


func _ready() -> void:
	duration += delay
	use_smooth()
	super()
	opaque()
	if scorch:
		for point: Vector2 in points:
			if point.y > -4.0 and noise(int(point.x) + 77) > 0.4:
				Vfx.stain(global_position + Vector2(point.x * side, 0.0), randf_range(3.0, 6.0), SOOT)


func _paint(_t: float) -> void:
	if _time < delay:
		return
	var t := (_time - delay) / maxf(duration - delay, 0.01)
	for index: int in points.size():
		_flame(index, t)
	for index: int in points.size():
		_smoke(index, t)


## Uma chama: acende rápido (cada ponto no seu instante), tremula alto e
## baixo, e no fim encolhe para a folha pequena e some.
func _flame(index: int, t: float) -> void:
	var born := catch * noise(index + 40)
	var dies := 0.55 + 0.4 * noise(index + 41)
	if t < born or t > dies:
		return
	var local := (t - born) / (dies - born)
	var at: Vector2 = points[index]
	# Tremor: a chama sobe e desce de altura sozinha, cada uma no seu ritmo.
	var flicker := 0.5 + 0.5 * sin(_time * (9.0 + 5.0 * noise(index + 42)) + index * 1.7)
	var strength := minf(local / 0.12, 1.0) * (1.0 - smoothstep(0.55, 1.0, local))
	var tier := 0
	if big > 0.0 and noise(index + 43) < big and strength * (0.7 + 0.3 * flicker) > 0.6:
		tier = 1
	if strength < 0.18:
		# Brasa no fim: só um ponto aceso piscando.
		if flicker > 0.4:
			if smooth:
				FlameSheets.dot(self, at + Vector2(0, -1), 2.0, Color(0.7, 0.7, 0.7))
			else:
				draw_rect(Rect2(at.round() + Vector2(-1, -2), Vector2(2, 2)), PyreFx.FLAME)
		return
	var frame := int(_time * FPS + noise(index + 44) * FRAMES) % FRAMES
	var flip := noise(index + 45) > 0.5
	var sway := Vector2(roundf(sin(_time * 5.0 + index) * 1.0), 0.0)
	# Umas chamas mais escuras no meio das claras: profundidade, não parede.
	var tint := Color.WHITE if strength > 0.45 and noise(index + 46) > 0.35 else PyreFx.BACK_TINT
	if smooth:
		# Liso: a chama sobe e baixa contínua com a força, sem pular de folha.
		var cell := FlameSheets.cell(tier)
		var height := cell.y * (0.55 + 0.45 * strength) * (0.85 + 0.15 * flicker)
		FlameSheets.draw(self, tier, at + Vector2(sin(_time * 5.0 + index), 2.0), frame, flip, tint, true, false, height)
		return
	FlameSheets.draw(self, tier, at + sway + Vector2(0, 2), frame, flip, tint)


## Fumaça escura subindo do ponto enquanto a chama morre (e um pouco depois).
func _smoke(index: int, t: float) -> void:
	if noise(index + 60) > 0.65:
		return
	var start := 0.30 + 0.3 * noise(index + 61)
	if t < start:
		return
	var life := (t - start) / (1.0 - start)
	var at: Vector2 = points[index]
	var rise := 10.0 + 34.0 * life
	var drift := sin(life * 3.0 + index) * 4.0 + 6.0 * life * (noise(index + 62) - 0.3)
	var size := 2.0 + floorf(3.0 * life)
	var alpha := 0.55 * (1.0 - life)
	if smooth:
		FlameSheets.dot(self, at + Vector2(drift, -rise - 12.0), size * 1.6, Color(SMOKE, alpha))
		return
	var puff := (at + Vector2(drift, -rise - 12.0)).round()
	draw_rect(Rect2(puff, Vector2(size, size)), Color(SMOKE, alpha))
	draw_rect(Rect2(puff + Vector2(size * 0.5, -size * 0.6).round(), Vector2(size - 1.0, size - 1.0)), Color(SMOKE, alpha * 0.7))


## Pontos numa linha de chão de [param from] a [param to] (x), um a cada
## [param step] px, com um pouco de desordem.
static func ground_line(from: float, to: float, step: float = 7.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var x := from
	var index := 0
	while x <= to:
		out.append(Vector2(roundf(x + (fmod(index * 37.0, 5.0) - 2.0)), 0.0))
		x += step
		index += 1
	return out


## Pontos no caminho de um arco (corte): centro [param center], raio
## [param arc_radius], do ângulo [param from] ao [param to] (radianos).
## Pontos abaixo do chão ficam no chão.
static func arc_line(center: Vector2, arc_radius: float, from: float, to: float, count: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for index: int in count:
		var u := float(index) / maxf(count - 1, 1)
		var point := center + Vector2.from_angle(lerpf(from, to, u)) * arc_radius
		point.y = minf(point.y + 10.0, 0.0)
		out.append(point.round())
	return out
