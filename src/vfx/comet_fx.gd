class_name CometFx
extends SkillFx
## I · Corte de Passagem (estilo liso): o avanço vira uma faixa de fogo que
## sai do ponto de partida e corre presa ao herói; quando o avanço acaba ela
## fica no ar e apaga. Quem estava no caminho fica com uma fenda acesa no
## corpo que abre em leque de fogo ([method Vfx.slit_fan]).
##
## Folha lisa smooth_comet (tools/art/gen_smooth_fx.py), esticada do ponto de
## partida até o herói. Só efeito: o dano é dos acertos da habilidade.

const SHEET := preload("res://assets/vfx/smooth/smooth_comet.png")
const FRAMES := 4
const FPS := 18.0
## Segundos que a faixa leva para apagar depois do avanço.
const FADE := 0.35

## Quem a faixa segue (o herói). Sem ele, ela fica parada em [member reach].
var owner_node: Node2D
## Segundos seguindo o herói (o tempo do avanço).
var follow: float = 0.16
## Comprimento mínimo (px) da faixa, para o avanço curto ainda ler.
var reach: float = 40.0

var _start: Vector2
var _end: Vector2
var _scanned: bool = false


func _init() -> void:
	light_energy = 1.2
	light_color = PyreFx.FLAME


func _ready() -> void:
	use_smooth()
	duration = follow + FADE
	super()
	_start = global_position + SideView.CHEST - Vector2(side * 12.0, 0.0)
	_end = _start + Vector2(side * 4.0, 0.0)


func _process(delta: float) -> void:
	if _time < follow and is_instance_valid(owner_node):
		var at := owner_node.global_position + SideView.CHEST + Vector2(side * 6.0, 2.0)
		if absf(at.x - _start.x) > absf(_end.x - _start.x):
			_end = Vector2(at.x, _start.y)
	elif not _scanned:
		_scanned = true
		_cut_path()
	if _light:
		_light.global_position = _end
	super(delta)


## Quem ficou no caminho ganha a fenda que abre em leque.
func _cut_path() -> void:
	var left := minf(_start.x, _end.x)
	var area := Rect2(left, _start.y - 26.0, absf(_end.x - _start.x) + 20.0, 52.0)
	for chest: Vector2 in Vfx.enemies_in(area, self):
		Vfx.slit_fan(chest, side, element, 0.05 + randf() * 0.1)


func _draw() -> void:
	var t := _time / duration
	var fade := 1.0 - clampf((_time - follow) / FADE, 0.0, 1.0)
	if fade <= 0.0:
		return
	var length := absf(_end.x - _start.x)
	var cell := Vector2(SHEET.get_width() / float(FRAMES), SHEET.get_height())
	var frame := int(_time * FPS) % FRAMES
	var height := cell.y / 3.0 * 0.75 * (0.7 + 0.3 * fade)
	# Depois do avanço a faixa afina e a cauda some primeiro.
	var tail := length * (1.0 - fade) * 0.7
	# Para a esquerda a largura fica negativa: a folha espelha e a cabeça
	# (borda da direita da folha) cai do lado do herói.
	var from := to_local(_start)
	var rect := Rect2(from.x + side * tail, from.y - height * 0.5, side * (length - tail), height)
	draw_texture_rect_region(SHEET, rect, Rect2(frame * cell.x, 0, cell.x, cell.y), Color(1, 1, 1, fade * (1.0 - t * 0.2)))
