class_name BackdraftFx
extends SkillFx
## A · Contrafogo, o puxão: o gancho pegou. A corrente de brasa estica de
## uma vez da lâmina do herói até o alvo ([FireTether]) e a meia-lua, virada,
## abraça por trás quem é puxado. Acaba quando o alvo chega (ou o tempo do
## puxão passa).
##
## Folhas lisas smooth_tether e smooth_wave (tools/art/gen_smooth_fx.py).
## Desenhado atrás dos atores: fogo não tapa herói nem inimigo. Só efeito.

const HOOK := preload("res://assets/vfx/smooth/smooth_wave.png")
const HOOK_FRAMES := 6
const FPS := 22.0
## Segundos para apagar depois que o alvo chega.
const FADE := 0.1
## Segundos para a corrente esticar depois que o gancho pega.
const SNAP := 0.08
## Tamanho da meia-lua (o gancho) no jogo.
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
	_from = FireTether.hand(puller)
	_to = pulled.global_position + SideView.CHEST
	return true


func _draw() -> void:
	var fade := 1.0 - clampf((_time - hold) / FADE, 0.0, 1.0)
	var rise := clampf(_time / 0.05, 0.0, 1.0)
	var along := _to - _from
	var way := -1.0 if along.x < 0.0 else 1.0
	# A corrente estica de uma vez (o tranco) e fica tesa enquanto ele puxa.
	var slack := 1.0 - clampf(_time / SNAP, 0.0, 1.0)
	FireTether.draw(self, to_local(_from), to_local(_to), _time, slack, fade * rise)
	# O gancho: a meia-lua virada, de barriga para o herói, abraçando o alvo por trás.
	var hook := Vector2(HOOK.get_width() / float(HOOK_FRAMES), HOOK.get_height())
	var frame := int(_time * FPS)
	draw_set_transform(to_local(_to), 0.0, Vector2(-way, 1.0))
	draw_texture_rect_region(HOOK, Rect2(-HOOK_SIZE.x + 6.0, -HOOK_SIZE.y * 0.5, HOOK_SIZE.x, HOOK_SIZE.y),
		Rect2((frame % HOOK_FRAMES) * hook.x, 0, hook.x, hook.y), Color(1, 1, 1, fade * rise))
	draw_set_transform(Vector2.ZERO)
