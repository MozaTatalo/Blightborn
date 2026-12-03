extends Node2D
## Autoload [code]CombatBoxes[/code]: mostra as caixas de combate por cima do
## jogo, para conferir se o golpe pega onde o desenho mostra.
##
## F3 liga e desliga (ou abra o jogo com [code]-- --boxes[/code]).
## Verde = onde cada um pode ser atingido ([Hurtbox]); apagado quando está
## invulnerável. Vermelho = golpe ligado naquele instante ([Hitbox] e
## [StrikeArea]).

## Grupo em que todo [Hitbox] e [Hurtbox] se inscreve.
const GROUP := &"combat_box"
const HURT := Color(0.35, 1.0, 0.45)
const HIT := Color(1.0, 0.25, 0.2)
## Um golpe dura poucos quadros: a marca dele fica este tempo (s) na tela.
const HIT_LINGER := 0.25

var enabled: bool = false:
	set(value):
		enabled = value
		visible = value
		set_process(value)

## Golpes recentes: { "rect": Rect2 | "circle": [centro, raio], "left": float }.
var _recent: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = RenderingServer.CANVAS_ITEM_Z_MAX
	enabled = "--boxes" in OS.get_cmdline_user_args()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F3:
		enabled = not enabled


func _process(delta: float) -> void:
	for mark: Dictionary in _recent:
		mark["left"] = float(mark["left"]) - delta
	_recent = _recent.filter(func(mark: Dictionary) -> bool: return float(mark["left"]) > 0.0)
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var hitbox := node as Hitbox
		if hitbox != null and hitbox.is_active():
			for shape: Dictionary in _shapes(hitbox):
				shape["left"] = HIT_LINGER
				_recent.append(shape)
	queue_redraw()


func _draw() -> void:
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var hurtbox := node as Hurtbox
		if hurtbox == null or not hurtbox.monitorable or not hurtbox.is_visible_in_tree():
			continue
		for shape: Dictionary in _shapes(hurtbox):
			_paint(shape, Color(HURT, 0.25 if hurtbox.invulnerable else 0.9), false)
	for mark: Dictionary in _recent:
		var strength := float(mark["left"]) / HIT_LINGER
		_paint(mark, Color(HIT, 0.25 * strength), true)
		_paint(mark, Color(HIT, strength), false)


## Formas de colisão de [param area], em coordenadas do mundo.
func _shapes(area: Area2D) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for child: Node in area.get_children():
		var node := child as CollisionShape2D
		if node == null or node.disabled:
			continue
		var at := node.global_position
		if node.shape is RectangleShape2D:
			var size := (node.shape as RectangleShape2D).size * node.global_scale.abs()
			found.append({"rect": Rect2(at - size * 0.5, size)})
		elif node.shape is CircleShape2D:
			found.append({"circle": [at, (node.shape as CircleShape2D).radius * absf(node.global_scale.x)]})
	return found


func _paint(shape: Dictionary, color: Color, filled: bool) -> void:
	if shape.has("rect"):
		draw_rect(shape["rect"], color, filled, -1.0 if filled else 1.0)
		return
	var circle: Array = shape["circle"]
	if filled:
		draw_circle(circle[0], circle[1], color)
	else:
		draw_arc(circle[0], circle[1], 0.0, TAU, 32, color, 1.0)
