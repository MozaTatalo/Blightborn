class_name BackdraftFx
extends SkillFx
## A · Contrafogo, o puxão: a meia-lua que acertou vira e volta trazendo o
## alvo, e o ar corre de volta para a lâmina. Riscos de fogo esticados do
## herói até o alvo (correm para o herói) e a meia-lua, virada, por trás de
## quem é puxado. Acaba quando o alvo chega (ou o tempo do puxão passa).
##
## Folhas lisas smooth_backdraft e smooth_wave (tools/art/gen_smooth_fx.py).
## Desenhado atrás dos atores: fogo não tapa herói nem inimigo. Só efeito.

const STREAKS := preload("res://assets/vfx/smooth/smooth_backdraft.png")
const HOOK := preload("res://assets/vfx/smooth/smooth_wave.png")
const STREAK_FRAMES := 6
const HOOK_FRAMES := 6
const FPS := 22.0
## Segundos para apagar depois que o alvo chega.
const FADE := 0.1
## Altura (px) da faixa de riscos e tamanho da meia-lua no jogo.
const BAND := 48.0
const HOOK_SIZE := Vector2(48.0, 76.0)
## Mais perto que isto (px) o alvo já chegou.
const ARRIVED := 34.0

## Quem puxa (o herói) e quem é puxado.
var puller: Node2D
var pulled: Node2D
## Tempo máximo (s) do puxão.
var hold: float = 0.6

var _from: Vector2
var _to: Vector2


func _init() -> void:
	light_energy = 0.9
	light_color = PyreFx.FLAME


func _ready() -> void:
	use_smooth()
	duration = hold + FADE
	super()
	_track()


func _process(delta: float) -> void:
	if _time < hold:
		if not _track() or absf(_to.x - _from.x) <= ARRIVED:
			# Chegou (ou alguém sumiu): começa a apagar agora.
			hold = _time
			duration = _time + FADE
	if _light:
		_light.global_position = _to
	super(delta)


## Atualiza as pontas; falso se o herói ou o alvo não existem mais.
func _track() -> bool:
	if not is_instance_valid(puller) or not is_instance_valid(pulled) or not pulled.is_inside_tree():
		return false
	var way := signf(pulled.global_position.x - puller.global_position.x)
	_from = puller.global_position + SideView.CHEST + Vector2(way * 12.0, 0.0)
	_to = pulled.global_position + SideView.CHEST
	return true


func _draw() -> void:
	var fade := 1.0 - clampf((_time - hold) / FADE, 0.0, 1.0)
	var rise := clampf(_time / 0.06, 0.0, 1.0)
	var tint := Color(1, 1, 1, fade * rise)
	var along := _to - _from
	var length := along.length()
	var frame := int(_time * FPS)
	if length > 12.0:
		var cell := Vector2(STREAKS.get_width() / float(STREAK_FRAMES), STREAKS.get_height())
		draw_set_transform(to_local(_from), along.angle(), Vector2.ONE)
		draw_texture_rect_region(STREAKS, Rect2(0.0, -BAND * 0.5, length, BAND),
			Rect2((frame % STREAK_FRAMES) * cell.x, 0, cell.x, cell.y), tint)
	# A meia-lua voltando: barriga para o herói, logo atrás do alvo.
	var way := -1.0 if along.x < 0.0 else 1.0
	var hook := Vector2(HOOK.get_width() / float(HOOK_FRAMES), HOOK.get_height())
	draw_set_transform(to_local(_to), 0.0, Vector2(-way, 1.0))
	draw_texture_rect_region(HOOK, Rect2(-HOOK_SIZE.x + 6.0, -HOOK_SIZE.y * 0.5, HOOK_SIZE.x, HOOK_SIZE.y),
		Rect2((frame % HOOK_FRAMES) * hook.x, 0, hook.x, hook.y), tint)
	draw_set_transform(Vector2.ZERO)
