extends CanvasLayer
## Autoload [code]SceneFlow[/code]: troca de cena com escurecimento.
##
## É o único lugar que conhece os caminhos das cenas do jogo. Quem quer mudar
## de lugar chama [method go_to_lobby], [method go_to_arena], [method go_to_training] ou
## [method go_to_room].

signal scene_changed(path: String)

const LOBBY := "res://src/world/lobby/lobby.tscn"
const ARENA := "res://src/world/test_arena/test_arena.tscn"
const TRAINING := "res://src/world/training/training.tscn"
## Cena única de todas as salas do mundo: qual sala montar vem do [code]WorldState[/code].
const ROOM := "res://src/world/rooms/room.tscn"
const FADE_OUT := 0.45
const FADE_IN := 0.6
## Passagem entre salas vizinhas: rápida, para andar pelo mundo não cansar.
const QUICK_OUT := 0.2
const QUICK_IN := 0.28

var _veil: ColorRect
var _busy: bool = false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_veil = ColorRect.new()
	_veil.color = Color(0.02, 0.01, 0.02, 0.0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_veil)


## Uma troca está em andamento (entradas devem ser ignoradas).
func is_busy() -> bool:
	return _busy


## [param quick]: chegou andando de uma sala vizinha (escurece menos tempo).
func go_to_lobby(quick: bool = false) -> void:
	go_to(LOBBY, quick)


func go_to_arena() -> void:
	go_to(ARENA)


func go_to_training() -> void:
	go_to(TRAINING)


## Sala do mundo apontada pelo [code]WorldState[/code].
func go_to_room() -> void:
	go_to(ROOM, true)


func go_to(path: String, quick: bool = false) -> void:
	if _busy:
		return
	_busy = true
	await _fade(1.0, QUICK_OUT if quick else FADE_OUT)
	GameFeel.reset()
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	scene_changed.emit(path)
	await _fade(0.0, QUICK_IN if quick else FADE_IN)
	_busy = false


func _fade(alpha: float, duration: float) -> void:
	var tween := create_tween()
	# Tempo real: um hitstop em andamento não pode travar a troca.
	tween.set_ignore_time_scale(true)
	tween.tween_property(_veil, ^"color:a", alpha, duration)
	await tween.finished
