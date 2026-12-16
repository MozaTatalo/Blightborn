extends Node2D
## Cena de uma sala do mundo. É uma só para todas: a sala montada é a que o
## [code]WorldState[/code] aponta, e o herói entra pela passagem por onde veio.
##
## Aqui fica só o que é do jogador local: pôr o herói na entrada, ajustar a
## câmera, notar quando ele cruza uma borda e fechar a incursão se ele
## morre. O que é da sala (quem vive nela) fica com o [RoomPopulation].

@export var map: RoomMap
@export var hero: Hero
@export var camera: RoomCamera
@export var darkness: CanvasModulate

## Tempo (s) para apertar a tecla de abandonar de novo e confirmar.
const ABANDON_CONFIRM := 2.5
## Tempo (s) entre cumprir a missão e voltar ao Refúgio.
const MISSION_LINGER := 4.0

var _leaving: bool = false
## Até quando (s, relógio do jogo) o segundo aperto confirma o abandono.
var _abandon_until: float = 0.0
## Último lugar seguro, para devolver o herói se ele sair da sala por onde não há passagem.
var _safe_point: Vector2


func _ready() -> void:
	if map == null or hero == null:
		return
	var layout := map.layout
	if darkness:
		darkness.color = layout.darkness
	# A hora do mundo só pinta o mundo aberto; a missão fica como foi pintada.
	if WorldState.mission_id == &"":
		DayTint.attach(self, darkness, map)
	# Sala aberta direto (editor, teste): começa uma incursão vazia.
	if not RunRecord.in_run:
		RunRecord.begin_run()
	WorldState.room_id = layout.id
	Sfx.ground = &"dirt" if layout.floor in [&"earth", &"soil"] else &"stone"
	Sfx.set_ambience(&"ambience_world" if layout.open_sky else &"ambience_crypt")
	# Sala de missão não conta: o mapa só mostra aonde se chegou andando.
	if WorldState.mission_id == &"":
		Profile.explore(layout.id)
	var entry: RoomExit = layout.exits.get(WorldState.arrival_exit)
	var waking := entry == null and layout.start != Vector2.INF
	if waking:
		# Sala de começo (a introdução): o herói acorda no ponto dela.
		hero.global_position = map.to_global(layout.start)
		hero.set_facing(Vector2.RIGHT)
	else:
		if entry == null:
			entry = layout.exits.values()[0]
		hero.global_position = map.to_global(layout.arrival_point(entry))
		hero.set_facing(Vector2(entry.arrive_facing, 0.0))
	hero.play_animation(&"idle")
	_safe_point = hero.global_position
	WorldState.restore_hero(hero)
	hero.died.connect(_on_hero_died)
	WorldState.mission_ended.connect(_on_mission_ended)
	WorldState.mission_abandoned.connect(_on_mission_abandoned)
	WorldState.mission_failed.connect(_on_mission_failed)
	# A sala é do servidor: os inimigos e o que acontece com o herói vêm dele.
	Net.enter_room(layout.id, hero, &"" if waking else entry.id)
	_build_raid_fire()
	_build_camp()
	_build_finds()
	if camera:
		camera.set_bounds(map.camera_bounds())
		camera.snap_to_target()


func _physics_process(_delta: float) -> void:
	if _leaving or hero == null or hero.health.is_dead:
		return
	# Missão: o grupo passou de sala e o servidor mandou ir junto.
	if WorldState.follow_mission(hero):
		_leaving = true
		return
	if map.ward != null and WorldState.mission_ward >= 0:
		map.ward.show_health(WorldState.mission_ward / 100.0)
	var layout := map.layout
	var point := map.to_local(hero.global_position)
	var exit := layout.exit_crossed(point)
	if exit != null:
		_leaving = true
		WorldState.travel(exit, hero)
		return
	# Rede de segurança: fora da sala sem passagem, volta ao último lugar seguro.
	if not layout.bounds().grow(RoomLayout.DEPTH).has_point(point):
		hero.global_position = _safe_point
		hero.velocity = Vector2.ZERO


## A fogueira da raid, se a sala tem uma: sentar nela abre os grupos.
func _build_raid_fire() -> void:
	var fire := map.layout.raid_fire
	if fire.is_empty() or WorldState.mission_id != &"":
		return
	var mission := MissionCatalog.find(fire["mission"])
	var hud := get_node_or_null(^"HUD")
	if mission == null or hud == null:
		return
	var menu := RaidFireMenu.new()
	menu.name = "RaidFireMenu"
	menu.hero = hero
	menu.mission = mission
	menu.room_id = map.layout.id
	hud.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var point := Interactable.new()
	point.name = "RaidFirePoint"
	point.prompt_title = "Sentar na fogueira"
	point.prompt_detail = "%s   ·   %s" % [mission.title, mission.goal_text()]
	point.prompt_color = Color(0.9, 0.5, 0.2)
	add_child(point)
	point.global_position = map.to_global(fire["at"])
	point.mark(map.prop_sprite(&"campfire", point.global_position))
	point.interacted.connect(menu.open)


## Achados da sala ([Finds]) que esta conta ainda não pegou: id -> peça.
var _finds: Dictionary = {}


func _build_finds() -> void:
	if WorldState.mission_id != &"" or map.layout.finds.is_empty():
		return
	for find: Dictionary in map.layout.finds:
		if Profile.state.has_found(find["id"]):
			continue
		var glint := FindGlint.make(find)
		hero.get_parent().add_child(glint)
		glint.global_position = map.to_global(find["at"])
		_finds[find["id"]] = glint
	if not _finds.is_empty():
		Profile.changed.connect(_on_finds_changed)


## O servidor disse que um achado foi pego: some do chão com o texto.
func _on_finds_changed() -> void:
	for find_id: StringName in _finds.keys():
		if not Profile.state.has_found(find_id):
			continue
		var glint: FindGlint = _finds[find_id]
		_finds.erase(find_id)
		if is_instance_valid(glint):
			glint.taken(Finds.pickup_text(glint.kind, Profile.state))


## Fundo escuro da cela e o preso atrás das grades: os dois por baixo das
## peças do cenário (a grade [code]cell_open[/code] fica na frente dele) e
## por cima da parede do fundo.
const CAGE_Z := -13
const CAGE_SIZE := Vector2(56.0, 68.0)


func _cage(survivor: RefugeSurvivor, feet: Vector2) -> void:
	var dark := ColorRect.new()
	dark.name = "CellDark"
	dark.color = Color(0.1, 0.085, 0.08)
	dark.size = CAGE_SIZE
	dark.z_index = CAGE_Z
	hero.get_parent().add_child(dark)
	dark.global_position = feet - Vector2(CAGE_SIZE.x * 0.5, CAGE_SIZE.y)
	survivor.z_index = CAGE_Z
	survivor.modulate = Color(1.05, 1.0, 0.95)


## O acampamento, se a sala é um: a gente de fundo e a fogueira que a região
## acende junta (apagada até a obra ficar de pé).
func _build_camp() -> void:
	var layout := map.layout
	var hud := get_node_or_null(^"HUD")
	if WorldState.mission_id != &"" or hud == null:
		return
	var voices: Array[RefugeSurvivor] = []
	for entry: Dictionary in layout.bystanders:
		var until: StringName = entry.get("until", &"")
		if until != &"" and WorldKeys.has(Profile.state, until):
			continue
		var span: Vector2 = entry["span"]
		var survivor := RefugeSurvivor.make(entry["who"], Vector2.ZERO, Vector2.ZERO)
		if entry.get("caged", false):
			_cage(survivor, map.to_global(entry["at"]))
		hero.get_parent().add_child(survivor)
		survivor.global_position = map.to_global(entry["at"])
		survivor.span = Vector2(map.to_global(Vector2(span.x, 0.0)).x, map.to_global(Vector2(span.y, 0.0)).x)
		voices.append(survivor)
	if not voices.is_empty():
		# Os guardas também contam o que viram, como a gente do Refúgio.
		var murmur := RefugeMurmur.new()
		murmur.name = "Murmur"
		murmur.hero = hero
		murmur.speakers = voices
		add_child(murmur)
	if layout.camp_fire.is_empty():
		return
	var tree_menu := TreeMenu.new()
	var class_menu := ClassSelectMenu.new()
	var hero_menu: ListMenu = (load("res://src/ui/lobby/hero_select_menu.gd") as GDScript).new()
	var menu := CampFireMenu.new()
	# Trocou de herói ou de arma: a sala é montada de novo com a ficha nova.
	var reload := func() -> void:
		WorldState.reload_room()
	hero_menu.set(&"class_menu", class_menu)
	hero_menu.set(&"reload", reload)
	class_menu.reload = reload
	menu.hero_menu = hero_menu
	menu.tree_menu = tree_menu
	for entry: Array in [[menu, "CampFireMenu"], [tree_menu, "TalentMenu"], [hero_menu, "HeroSelectMenu"], [class_menu, "ClassSelectMenu"]]:
		var list: ListMenu = entry[0]
		list.name = entry[1]
		list.hero = hero
		hud.add_child(list)
		list.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var point := Interactable.new()
	point.name = "CampFirePoint"
	point.prompt_color = Color(0.9, 0.5, 0.2)
	add_child(point)
	point.global_position = map.to_global(layout.camp_fire["at"])
	point.mark(map.prop_sprite(&"campfire", point.global_position))
	point.interacted.connect(menu.open)
	var fire := map.prop_node(&"campfire", point.global_position) as Brazier
	var show_state := func() -> void:
		var lit := WorldState.camp_lit()
		if fire:
			fire.lit = lit
		point.prompt_title = "Sentar na fogueira" if lit else "Fogueira apagada"
		point.prompt_detail = "descansar, pegar ataduras, trocar de build" if lit else "junte lenha (cinzas) com os outros para acender"
	show_state.call()
	WorldState.works_changed.connect(show_state)


## Em raid, dois apertos da tecla de abandonar voltam ao Refúgio.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"leave_mission") and WorldState.mission_id != &"" and not _leaving \
			and hero != null and not hero.health.is_dead:
		var now := Time.get_ticks_msec() / 1000.0
		if now <= _abandon_until:
			Net.request({"do": "mission_leave"})
		else:
			# Dois apertos: ninguém abandona sem querer no meio da luta.
			_abandon_until = now + ABANDON_CONFIRM
			WorldState.abandon_asked.emit()


## A missão acabou: quem a cumpriu volta ao Refúgio com o que carrega.
func _on_mission_ended(won: bool, _ashes: int) -> void:
	if not won or _leaving:
		return
	_leaving = true
	WorldState.note_deed(&"sos_helped" if WorldState.mission_helper else &"mission_won")
	await get_tree().create_timer(MISSION_LINGER).timeout
	RunRecord.finish(0, WorldState.kills, true)
	WorldState.arrival_exit = &""
	WorldState.rest()
	SceneFlow.go_to_surely(SceneFlow.LOBBY)


## O servidor aceitou o abandono: volta já, com as ataduras que sobraram.
func _on_mission_abandoned() -> void:
	if _leaving:
		return
	_leaving = true
	WorldState.note_deed(&"mission_abandoned")
	RunRecord.carried_ashes = 0
	RunRecord.finish(0, WorldState.kills, true)
	WorldState.arrival_exit = &""
	WorldState.rest()
	SceneFlow.go_to_surely(SceneFlow.LOBBY)


## O que o grupo defendia caiu: volta com as ataduras, sem as cinzas daqui.
func _on_mission_failed() -> void:
	if _leaving:
		return
	_leaving = true
	WorldState.note_deed(&"mission_failed")
	await get_tree().create_timer(MISSION_LINGER).timeout
	RunRecord.carried_ashes = 0
	RunRecord.finish(0, WorldState.kills, true)
	WorldState.arrival_exit = &""
	WorldState.rest()
	SceneFlow.go_to_surely(SceneFlow.LOBBY)


func _on_hero_died() -> void:
	WorldState.note_deed(&"died")
	RunRecord.finish(0, WorldState.kills, false)
	WorldState.fall()
