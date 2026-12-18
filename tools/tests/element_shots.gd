extends SceneTree
## Fotografa os efeitos de fogo do Aurélio sobre um fundo de DIA (claro) e
## um de NOITE (escuro), lado a lado, para comparar a pintura por elemento
## (ver [ElementPalette]) antes e depois e entre elementos.
##
## Uso (precisa de tela; no container: xvfb-run):
##   godot --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 60 \
##     -s tools/tests/element_shots.gd -- <pasta> [elemento] [conjunto] [a_cada] [estilo]
## [estilo]: smooth (efeitos lisos, experimento) ou pixel.
## [elemento]: fire (padrão), off (desenho original), rot, frost, blood, holy,
## shadow. Ignorado se o
## jogo ainda não tem ElementPalette (captura do "antes").
## [conjunto]: a (golpes e habilidades), b (pira, despertado, queimando),
## c (cortes lisos), d (X, Sete Covas, pira, queimando) ou e (concentração,
## carga, brasas do despertado, risco, inferno).
## Salva <pasta>/f<quadro>.png em alguns instantes depois de soltar tudo
## ([a_cada] > 0: um quadro a cada tantos, do início ao fim, para montar GIF).

const SETS := {
	"a": [&"fire_slash", &"fire_cleave", &"fire_halfmoon", &"fire_x", &"fire_moon"],
	"b": [&"pyre", &"eruption", &"gold_pyre", &"fire_grave", &"burning"],
	"c": [&"fire_slash", &"fire_rising", &"fire_cleave", &"fire_halfmoon", &"burst"],
	"d": [&"fire_x", &"fire_grave", &"pyre", &"gold_pyre", &"burning"],
	"e": [&"cast", &"charge", &"orbit", &"fire_scar", &"inferno"],
}
const SHOTS: Array[int] = [5, 10, 16, 24, 34]
const DAY_SKY := Color(0.66, 0.72, 0.78)
const DAY_GROUND := Color(0.45, 0.38, 0.30)
const NIGHT_SKY := Color(0.07, 0.06, 0.10)
const NIGHT_GROUND := Color(0.17, 0.14, 0.12)

var _folder: String
var _kinds: Array = []
var _frame: int = -1
var _scene: Node2D
var _shots: Array[int] = SHOTS


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_folder = args[0]
	var element := StringName(args[1]) if args.size() > 1 else &"fire"
	_kinds = SETS[args[2] if args.size() > 2 else "a"]
	if args.size() > 3 and int(args[3]) > 0:
		_shots = []
		for at: int in range(0, 60, int(args[3])):
			_shots.append(at)
	DirAccess.make_dir_recursive_absolute(_folder)
	if ResourceLoader.exists("res://src/vfx/element_palette.gd"):
		var palette: Script = load("res://src/vfx/element_palette.gd")
		palette.set(&"override", element if element != &"fire" else &"")
		if args.size() > 4:
			palette.set(&"style", StringName(args[4]))
	_build()
	process_frame.connect(_on_frame)


func _build() -> void:
	_scene = Node2D.new()
	root.add_child(_scene)
	for row: int in 2:
		var top := row * 180.0
		_rect(Rect2(0, top, 640, 150), DAY_SKY if row == 0 else NIGHT_SKY)
		_rect(Rect2(0, top + 150, 640, 30), DAY_GROUND if row == 0 else NIGHT_GROUND)
	var entities := Node2D.new()
	entities.name = "Entities"
	_scene.add_child(entities)
	# Silhueta do Aurélio (parado) em cada efeito, para ver se o fogo cobre.
	var hero_sheet: Texture2D = load("res://assets/sprites/heroes/wanderer.png")
	for row: int in 2:
		for index: int in _kinds.size():
			var dummy := Sprite2D.new()
			dummy.texture = hero_sheet
			dummy.region_enabled = true
			dummy.region_rect = Rect2(0, 0, 128, 128)
			dummy.centered = false
			dummy.offset = Vector2(-64, -100)
			dummy.position = _feet(row, index)
			entities.add_child(dummy)
			if _kinds[index] == &"burning":
				dummy.flip_h = true
	var layer := Node2D.new()
	layer.add_to_group(&"vfx_layer")
	_scene.add_child(layer)
	var decals := Node2D.new()
	decals.add_to_group(&"ground_decals")
	_scene.add_child(decals)
	var camera := Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	_scene.add_child(camera)


func _rect(area: Rect2, color: Color) -> void:
	var rect := ColorRect.new()
	rect.position = area.position
	rect.size = area.size
	rect.color = color
	_scene.add_child(rect)


func _feet(row: int, index: int) -> Vector2:
	return Vector2(52.0 + index * 126.0, row * 180.0 + 150.0)


func _fire() -> void:
	var vfx: Node = root.get_node(^"Vfx")
	for row: int in 2:
		for index: int in _kinds.size():
			var kind: StringName = _kinds[index]
			var at := _feet(row, index)
			match kind:
				&"burst":
					vfx.call(&"smooth_burst", at + Vector2(30, -26), 1.0, &"fire", true)
				&"burning":
					var target: Node2D = _scene.get_node(^"Entities").get_child(row * _kinds.size() + index)
					load("res://src/vfx/burning_fx.gd").call(&"kindle", target, 3.0)
				&"fire_x":
					vfx.call(&"skill", kind, at, 1.0, Color.WHITE, 24.0, 20.0, false, 0.43)
				&"cast":
					vfx.call(&"cast", at, Color(1.0, 0.45, 0.10), 3, &"fire")
					vfx.call(&"embers", at + Vector2(0, -30), 6, &"fire")
				&"charge":
					vfx.call(&"charge", at, Color(1.0, 0.45, 0.10), 0.6, 46.0, &"fire")
				&"orbit":
					vfx.call(&"ember_orbit", at, 1.0, 0.6, &"fire")
				&"fire_scar":
					vfx.call(&"skill", kind, at, 1.0, Color.WHITE, 20.0, 30.0, false, 0.4)
				&"fire_grave":
					for cut: int in 7:
						vfx.call(&"skill", kind, at, 1.0, Color.WHITE, 26.0, 16.0 + 11.0 * cut, false, 0.25)
				&"pyre", &"eruption", &"gold_pyre", &"inferno":
					vfx.call(&"skill", kind, at + Vector2(30, 0), 1.0, Color.WHITE, 36.0, 0.0, true)
				_:
					vfx.call(&"skill", kind, at, 1.0, Color.WHITE, 34.0, 26.0, true)


func _on_frame() -> void:
	_frame += 1
	if _frame == 10:
		_fire()
	var since := _frame - 10
	if since in _shots:
		root.get_texture().get_image().save_png("%s/f%02d.png" % [_folder, since])
	if since > _shots[-1]:
		quit()
