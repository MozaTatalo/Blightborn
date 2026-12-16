class_name BossBarks
extends Node2D
## Falas de chefe: uma frase curta sobe por cima da cabeça dele e some, no
## mesmo jeito das vozes do Refúgio ([RefugeMurmur]). Sem som.
##
## Quem dispara é a animação ([signal Enemy.animation_requested]), então vale
## igual no jogo sem rede e no boneco do cliente (cada um sorteia a sua
## frase; é só clima). As frases são PROVISÓRIAS: o texto é do Italo.
##
## Uso: [code]@export var barks[/code] em [Enemy] com o nome do jogo de falas
## ([constant LINES]); o próprio Enemy cria este nó.

const FONT := preload("res://assets/fonts/GermaniaOne.ttf")
const TEXT := Color(0.86, 0.80, 0.90)
const SIZE := 12
const WIDTH := 220.0
## Quanto (s) uma fala fica na tela: base + por letra.
const SHOWN_BASE := 2.4
const SHOWN_PER_CHAR := 0.05
## Espera mínima (s) entre uma fala e outra (as marcadas com "!" furam).
const GAP := 5.0

## jogo de falas -> momento -> frases. O momento é o nome da animação que o
## dispara; "cut" = a corda arrebentou (atordoado logo depois de segurar).
## Momentos com "!" na frente falam mesmo dentro da espera.
const LINES := {
	&"executioner": {
		&"spawn": ["Mais um pescoço subiu a torre.", "Subiram até aqui para morrer no alto."],
		&"raise": ["Culpados. Todos.", "Desçam. A sentença é de vocês."],
		&"!rage": ["Chega de julgamento.", "Agora, a forca."],
		&"hoist": ["Balance.", "Quieto. Já acaba.", "Sinta o peso da sentença."],
		&"!cut": ["Cortaram a minha corda?!", "A corda sempre volta."],
		&"yank": ["Pronto.", "Próximo."],
		&"!dead": ["A corda... enfim.", "Quem vai me... enforcar agora?"],
	},
}

var bark_set: StringName = &""
## Altura (px) da cabeça acima dos pés.
var head: float = 150.0

var _enemy: Enemy
var _text: String = ""
var _shown: float = 0.0
var _left: float = 0.0
var _since: float = 99.0
var _previous: StringName = &""


static func attach(to: Enemy, set_name: StringName, head_height: float) -> BossBarks:
	var node := BossBarks.new()
	node.name = "BossBarks"
	node._enemy = to
	node.bark_set = set_name
	node.head = head_height
	node.z_index = 20
	to.add_child(node)
	to.animation_requested.connect(node._on_animation)
	return node


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat


func _process(delta: float) -> void:
	_since += delta
	if _left > 0.0:
		_left -= delta
		queue_redraw()


func _on_animation(animation: StringName) -> void:
	var moment := animation
	# Atordoado logo depois de segurar alguém: arrebentaram a corda.
	if animation == &"stagger" and _previous in [&"hoist", &"hoist_hold"]:
		moment = &"cut"
	_previous = animation
	say(moment)


## Fala uma frase do [param moment], se houver e se a espera deixar.
func say(moment: StringName) -> bool:
	var lines: Dictionary = LINES.get(bark_set, {})
	var forced := StringName("!" + String(moment))
	var pool: Array = lines.get(forced, lines.get(moment, []))
	if pool.is_empty() or (not lines.has(forced) and _since < GAP):
		return false
	_text = pool.pick_random()
	_shown = SHOWN_BASE + _text.length() * SHOWN_PER_CHAR
	_left = _shown
	_since = 0.0
	queue_redraw()
	return true


func _draw() -> void:
	if _left <= 0.0 or _text == "":
		return
	# Não vira com ele: o texto fica sempre de pé, centrado na cabeça.
	var alpha := clampf(_left / 0.6, 0.0, 1.0) * clampf((_shown - _left) / 0.25, 0.0, 1.0)
	var block := FONT.get_multiline_string_size(_text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, SIZE)
	var rise := (_shown - _left) * 4.0
	var origin := Vector2(-WIDTH * 0.5, -head - rise - block.y + FONT.get_ascent(SIZE))
	draw_multiline_string(FONT, origin + Vector2.ONE, _text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, SIZE, -1, Color(0, 0, 0, alpha * 0.9))
	draw_multiline_string(FONT, origin, _text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, SIZE, -1, Color(TEXT, alpha))
