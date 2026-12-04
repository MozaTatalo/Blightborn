extends Control
## Informações da sala: nome dela ao entrar e abates (canto superior
## direito; as cinzas ficam no inventário), barra de vida do chefe e avisos grandes no centro.

const TEXT := Color(0.82, 0.78, 0.70)
const TEXT_DIM := Color(0.55, 0.52, 0.48)
const BLOOD := Color(0.70, 0.12, 0.10)
const EMBER := Color(0.85, 0.52, 0.22)
const FRAME := Color(0.04, 0.03, 0.03, 0.9)
const BANNER_TIME := 3.2
const HINT_TIME := 10.0
const BOSS_BAR := Vector2(260.0, 6.0)

@export var map: RoomMap
@export var population: RoomPopulation

var _banner_text: String = ""
var _banner_sub: String = ""
var _banner_left: float = 0.0
var _banner_color: Color = TEXT
var _hint_left: float = 0.0
## Fração de vida mostrada (escoa atrás da real, como a do herói).
var _boss_ghost: float = 1.0
var _font: Font
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	# O ferro do selo da região é arte fina, reduzida: precisa de filtro liso.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if population:
		population.boss_fell.connect(_on_boss_fell)
	WorldState.region_event_started.connect(_on_region_event_started)
	WorldState.region_event_ended.connect(_on_region_event_ended)
	WorldState.mission_ended.connect(_on_mission_ended)
	WorldState.abandon_asked.connect(_on_abandon_asked)
	WorldState.mission_failed.connect(_on_mission_failed)
	WorldState.gate_opened.connect(_on_gate_opened)
	WorldState.global_boss_changed.connect(_on_global_boss_changed)
	if map:
		if not map.is_node_ready():
			await map.ready
		var mission := WorldState.mission()
		if mission != null:
			# Na primeira sala, o nome da missão; nas outras, o da sala.
			var stage: int = MissionRooms.parse(map.layout.id).get("stage", 0)
			var count := "sala %d de %d" % [stage + 1, mission.rooms]
			if stage == 0:
				_banner(mission.title.to_upper(), "%s   ·   %s" % [mission.objective, count], EMBER)
			else:
				_banner(map.layout.title.to_upper(), "%s   ·   %s" % [count, map.layout.subtitle], EMBER)
		else:
			_banner(map.layout.title.to_upper(), map.layout.subtitle, TEXT)
		# A dica dos controles só na primeira sala depois do Refúgio.
		if WorldState.kills == 0 and map.layout.exits.values().any(_leads_to_refuge):
			_hint_left = HINT_TIME


func _leads_to_refuge(exit: RoomExit) -> bool:
	return exit.to_room == WorldAtlas.REFUGE


func _process(delta: float) -> void:
	_time += delta
	_banner_left = maxf(_banner_left - delta, 0.0)
	_hint_left = maxf(_hint_left - delta, 0.0)
	if _boss() != null:
		_boss_ghost = maxf(_boss_ghost - delta * 0.4, _boss_ratio())
	queue_redraw()


func _draw() -> void:
	var width := size.x
	if map and map.layout:
		_text(map.layout.title.to_upper(), Vector2(width - 208, 14), 200, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT)
	_text("ABATES %d" % WorldState.kills, Vector2(width - 108, 24), 100, HORIZONTAL_ALIGNMENT_RIGHT, 8, TEXT_DIM)
	_text(_carried_line(), Vector2(8, 84), 300, HORIZONTAL_ALIGNMENT_LEFT, 8, TEXT_DIM)
	if WorldState.mission() != null:
		_text(_mission_line(), Vector2(8, 94), 400, HORIZONTAL_ALIGNMENT_LEFT, 8, EMBER)
	else:
		RegionSeal.draw(self, Vector2(width * 0.5, 20.0), _font, _time, true)

	var boss := _boss()
	if boss != null:
		# A barra aparece quando a luta começa: ele notou alguém ou já apanhou.
		if boss.alerted or _boss_ratio() < 1.0:
			_draw_boss_bar()
	elif map and map.layout and map.layout.boss() != null:
		var left := WorldState.boss_respawn_left(map.layout.id)
		if left > 0.0:
			@warning_ignore("integer_division")
			_text("%s se ergue de novo em %d:%02d" % [map.layout.boss().title, int(left) / 60, int(left) % 60],
				Vector2(0, 66), width, HORIZONTAL_ALIGNMENT_CENTER, 8, TEXT_DIM)
			var slayer: String = WorldState.boss_slayers.get(map.layout.id, "")
			if slayer != "":
				_text("golpe final de %s" % slayer, Vector2(0, 76), width, HORIZONTAL_ALIGNMENT_CENTER, 8, TEXT_DIM)

	if _banner_left > 0.0:
		var alpha := clampf(_banner_left / 0.8, 0.0, 1.0) * clampf((BANNER_TIME - _banner_left) / 0.3, 0.0, 1.0)
		# Em missão a linha do objetivo ocupa a altura de sempre: o aviso desce.
		var drop := 26.0 if WorldState.mission() != null else 0.0
		_text(_banner_text, Vector2(0, 84 + drop), width, HORIZONTAL_ALIGNMENT_CENTER, 16, Color(_banner_color, alpha))
		_text(_banner_sub, Vector2(0, 98 + drop), width, HORIZONTAL_ALIGNMENT_CENTER, 8, Color(TEXT_DIM, alpha))

	if _hint_left > 0.0:
		_text(
			Controls.hint(true) + "   ·   Esc controles",
			Vector2(0, size.y - 10), width, HORIZONTAL_ALIGNMENT_CENTER, 8,
			Color(TEXT_DIM, clampf(_hint_left / 2.0, 0.0, 1.0)),
		)


func _draw_boss_bar() -> void:
	var origin := Vector2((size.x - BOSS_BAR.x) * 0.5, size.y - 62.0)
	_text(population.boss_title.to_upper(), origin + Vector2(0, -4), BOSS_BAR.x, HORIZONTAL_ALIGNMENT_CENTER, 8, TEXT)
	draw_rect(Rect2(origin - Vector2.ONE, BOSS_BAR + Vector2(2, 2)), FRAME)
	draw_rect(Rect2(origin, Vector2(BOSS_BAR.x * _boss_ghost, BOSS_BAR.y)), Color(0.9, 0.82, 0.7))
	draw_rect(Rect2(origin, Vector2(BOSS_BAR.x * _boss_ratio(), BOSS_BAR.y)), BLOOD)


## O chefe da sala, se estiver de pé.
func _boss() -> Enemy:
	return population.boss if population and is_instance_valid(population.boss) else null


func _boss_ratio() -> float:
	var boss := _boss()
	return float(boss.health.current_health) / float(boss.health.max_health)


func _banner(text: String, sub: String, color: Color) -> void:
	_banner_text = text
	_banner_sub = sub
	_banner_color = color
	_banner_left = BANNER_TIME


func _text(text: String, at: Vector2, width: float, align: HorizontalAlignment, font_size: int, color: Color) -> void:
	draw_string(_font, at + Vector2.ONE, text, align, width, font_size, Color(0, 0, 0, color.a * 0.8))
	draw_string(_font, at, text, align, width, font_size, color)


## O que o herói trouxe para a incursão, em uma linha.
func _carried_line() -> String:
	var parts: PackedStringArray = []
	if RunRecord.bandages > 0:
		parts.append("%s atadura %d/%d" % [Controls.key(&"use_item"), RunRecord.bandages, maxi(WorldState.bandage_carry(), RunRecord.bandages)])
	for supply_id: StringName in RunRecord.active_supplies:
		parts.append(SupplyCatalog.find(supply_id).title.to_lower())
	return "   ·   ".join(parts)


## A missão em uma linha: objetivo, progresso e o Sinal de Socorro.
func _mission_line() -> String:
	var mission := WorldState.mission()
	var line := "MISSÃO · sala %d de %d · %s" % [WorldState.mission_stage, mission.rooms, _stage_line(mission)]
	if WorldState.mission_sos:
		line += "   ·   sinal de socorro aceso"
	else:
		line += "   ·   %s sinal de socorro" % Controls.key(&"sos")
	return line + "   ·   %s abandonar" % Controls.key(&"leave_mission")


## O que falta fazer na sala de agora.
func _stage_line(mission: MissionData) -> String:
	var last := WorldState.mission_stage >= mission.rooms
	if last and mission.goal == MissionData.Goal.DEFEND:
		var left := maxi(WorldState.mission_total - WorldState.mission_progress, 0)
		@warning_ignore("integer_division")
		return "defenda a pira por %d:%02d · pira %d%%" % [left / 60, left % 60, maxi(WorldState.mission_ward, 0)]
	if WorldState.mission_open:
		if WorldState.mission_group > 1:
			return "passagem aberta: todos na porta · %d/%d" % [WorldState.mission_at_gate, WorldState.mission_group]
		return "passagem aberta: vá até a porta"
	if last:
		return "derrube %s" % (map.layout.boss().title if map and map.layout and map.layout.boss() != null else "o chefe")
	return "derrube todos · %d/%d" % [WorldState.mission_progress, WorldState.mission_total]


func _on_gate_opened() -> void:
	_banner("PASSAGEM ABERTA", "ela só leva o grupo com todos os vivos na porta", EMBER)


func _on_mission_failed() -> void:
	_banner("MISSÃO PERDIDA", "a pira apagou   ·   você volta com as ataduras, sem as cinzas daqui", BLOOD)


func _on_global_boss_changed(awake: bool) -> void:
	if awake:
		_banner("%s DESPERTOU" % WorldAtlas.GLOBAL_BOSS_TITLE.to_upper(),
			"no %s   ·   a vida dela é uma só, para a região inteira" % WorldAtlas.build(WorldAtlas.GLOBAL_BOSS_ROOM).title, BLOOD)
		Sfx.play(&"bell", -2.0)


func _on_abandon_asked() -> void:
	_banner("ABANDONAR A MISSÃO?", "aperte %s de novo   ·   você volta com as ataduras, sem as cinzas daqui" % Controls.key(&"leave_mission"), BLOOD)


func _on_mission_ended(won: bool, ashes: int) -> void:
	if won:
		_banner("MISSÃO CUMPRIDA", "+%d cinzas guardadas   ·   de volta ao Refúgio" % ashes, EMBER)
		Sfx.play(&"bell", -2.0)
	else:
		_banner("MISSÃO CUMPRIDA SEM VOCÊ", "os mortos não recebem", BLOOD)


func _on_region_event_started(kind: int) -> void:
	var subs: Array[String] = [
		"",
		"ela não aceita perder: abata os que brotam antes que a região volte a apodrecer",
		"eles saem todos de uma vez: abata o bastante e a praga recua",
		"os vivos também vêm buscar o que é seu",
	]
	_banner(WorldState.event_title(kind).to_upper(), subs[clampi(kind, 0, 3)], BLOOD)
	Sfx.play(&"bell", -2.0)


func _on_region_event_ended(kind: int, won: bool) -> void:
	if won:
		_banner("%s: VENCIDO" % WorldState.event_title(kind).to_upper(), "quem ajudou recebe as cinzas no Refúgio", EMBER)
	else:
		_banner("%s: PERDIDO" % WorldState.event_title(kind).to_upper(), "a praga avança sobre a região", BLOOD)


func _on_boss_fell(title: String) -> void:
	_banner("%s CAIU" % title.to_upper(), "por enquanto: o que a praga ergue, ela ergue de novo", EMBER)
	Sfx.play(&"bell", -2.0)
