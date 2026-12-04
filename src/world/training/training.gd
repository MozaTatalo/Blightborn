extends Node2D
## Pátio de Treino: o herói, um boneco que não cai e nada a perder.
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


func _ready() -> void:
	Profile.practice = true
	if map == null or hero == null:
		return
	hero.mana.infinite = true
	hero.free_skills = true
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
	if camera:
		camera.snap_to_target()


func _exit_tree() -> void:
	Profile.practice = false
