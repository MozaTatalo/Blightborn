extends Node2D
## Pátio de Treino: o herói, um boneco que não cai e nada a perder.
## Tem também a Carcaça de treino: um inimigo de verdade que não morre nem
## ataca, só apanha e reage (sobe no lançador, quica no martelo, voa na
## estocada), com o contador de combo na tela. Todos os golpes da árvore
## ficam liberados aqui.
##
## Aqui as habilidades não gastam mana nem têm recarga, e o nível de cada
## uma troca de graça no quadro de treino ([TrainingMenu]). Nada do que se
## escolhe aqui é gravado: saindo, valem de novo os níveis comprados.

@export var map: ArenaMap
@export var hero: Hero
@export var camera: SideCamera
@export var dummy: Node2D
@export var exit_point: Interactable
@export var board_point: Interactable
@export var menu: ListMenu

const SPARRING_SCENE := "res://src/actors/enemies/husk/husk.tscn"

## A Carcaça de treino (nasce no [method _ready]).
var sparring: Enemy


func _ready() -> void:
	Profile.practice = true
	if map == null or hero == null:
		return
	hero.mana.infinite = true
	hero.free_skills = true
	hero.moves_free = true
	DayTint.attach(self, get_node_or_null(^"Darkness") as CanvasModulate, map)
	hero.set_facing(Vector2.RIGHT)
	hero.play_animation(&"idle")
	if dummy:
		dummy.global_position = map.marker_position(&"dummy")
	if exit_point:
		exit_point.global_position = map.marker_position(&"exit")
		exit_point.interacted.connect(SceneFlow.go_to_lobby)
		exit_point.mark(map.prop_sprite(&"brazier", exit_point.global_position))
	if board_point:
		board_point.global_position = map.marker_position(&"board")
		board_point.mark(map.prop_sprite(&"crate", board_point.global_position))
		if menu:
			board_point.interacted.connect(menu.open)
	_spawn_sparring()
	if camera:
		camera.snap_to_target()


## Põe a Carcaça de treino no ponto dela, imortal e mansa, e liga o
## contador de combo nela.
func _spawn_sparring() -> void:
	if not map.layout.markers.has(&"sparring"):
		return
	sparring = (load(SPARRING_SCENE) as PackedScene).instantiate() as Enemy
	sparring.name = "Sparring"
	sparring.sparring = true
	sparring.xp_reward = 0
	hero.get_parent().add_child(sparring)
	sparring.global_position = map.marker_position(&"sparring")
	sparring.home = sparring.global_position
	sparring.health.undying = true
	sparring.set_facing(Vector2.LEFT)
	var hud := get_node_or_null(^"HUD")
	if hud != null:
		var counter := ComboCounter.new()
		counter.name = "ComboCounter"
		hud.add_child(counter)
		counter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		counter.hero = hero
		counter.watch(sparring)


func _exit_tree() -> void:
	Profile.practice = false
