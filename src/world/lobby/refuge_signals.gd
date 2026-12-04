class_name RefugeSignals
extends Node2D
## Os sinais do pátio do Refúgio, que dizem sem palavras o que se passa na
## região: o [b]sino[/b] de alarme, que toca quando um evento começa ou o
## chefe global desperta, e o [b]estandarte de guerra[/b], solto no mastro
## enquanto o chefe global está de pé. (A chama do farol é o [PlagueBeacon].)
##
## Só mostra: quem decide tudo é o servidor, pelo [code]WorldState[/code].

## Altura (px) do eixo do sino acima do chão, no cavalete.
const BELL_HANG := 71.0
## O sino pende um nada à direita do meio do cavalete (px).
const BELL_SHIFT := 2.0
## Badaladas por chamado e o tempo entre elas (s).
const TOLLS := 3
const TOLL_GAP := 1.1
const SWING := 0.5

var _bell: Node2D
var _furled: Sprite2D
var _raised: Sprite2D
var _swing: float = 0.0
var _time: float = 0.0
var _tolls_left: int = 0
var _toll_wait: float = 0.0


## Monta os sinais nos pontos do mapa ([code]bell[/code] e [code]banner[/code]).
func setup(map: ArenaMap) -> void:
	z_index = -12  # no plano do cenário, atrás do chão e dos atores
	var catalog := PropCatalog.shared()
	_bell = Node2D.new()
	_bell.name = "Bell"
	add_child(_bell)
	_bell.global_position = map.marker_position(&"bell") + Vector2(BELL_SHIFT, -BELL_HANG)
	var bronze := catalog.make_sprite(&"bell")
	bronze.position = Vector2(0.0, catalog.prop_height(&"bell"))
	_bell.add_child(bronze)

	_furled = map.prop_sprite(&"banner_furled", map.marker_position(&"banner"))
	_raised = catalog.make_sprite(&"banner_war")
	_raised.name = "WarBanner"
	add_child(_raised)
	_raised.global_position = map.marker_position(&"banner")
	_show_banner(WorldState.global_boss_awake)

	WorldState.region_event_started.connect(func(_kind: int) -> void: ring())
	WorldState.global_boss_changed.connect(_on_global_boss_changed)


## Toca o sino: algumas badaladas, com o balanço.
func ring() -> void:
	_tolls_left = TOLLS
	_toll_wait = 0.0


func _process(delta: float) -> void:
	_time += delta
	if _tolls_left > 0:
		_toll_wait -= delta
		if _toll_wait <= 0.0:
			_toll_wait = TOLL_GAP
			_tolls_left -= 1
			_swing = SWING
			Sfx.play(&"bell", -3.0)
	_swing = move_toward(_swing, 0.0, delta * 0.22)
	if _bell:
		_bell.rotation = sin(_time * 5.5) * _swing
	if _raised and _raised.visible:
		_raised.skew = sin(_time * 1.7) * 0.035


func _on_global_boss_changed(awake: bool) -> void:
	_show_banner(awake)
	if awake:
		ring()


func _show_banner(raised: bool) -> void:
	if _raised:
		_raised.visible = raised
	if _furled:
		_furled.visible = not raised
