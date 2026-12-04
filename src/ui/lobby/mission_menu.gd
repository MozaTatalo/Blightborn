class_name MissionMenu
extends ListMenu
## O mural das missões: as missões predefinidas e os Sinais de Socorro acesos.
##
## Escolher uma missão toca a fala fixa dela e pede a missão ao servidor;
## responder a um sinal pede para entrar na missão de outro grupo. Quem
## leva o herói é o servidor ([method WorldState.start_mission]).

## Caixa em que a Coletora dá o recado da missão (opcional).
var dialogue: DialogueBox


func _ready() -> void:
	super()
	WorldState.sos_board_changed.connect(_on_board_changed)
	Profile.changed.connect(_on_board_changed)


func open() -> void:
	super()
	# Pede a conta de novo: o relógio do espólio só anda no servidor.
	Net.request({"do": "refresh"})


func _build() -> void:
	title = "A BRECHA"
	subtitle = "você atravessa com %d ataduras   ·   quem morre lá perde o que carrega" % mini(
		Profile.supply_count(SupplyCatalog.BANDAGE), WorldState.bandage_carry())
	if not WorldState.sos_board.is_empty():
		add_header("SINAIS DE SOCORRO   ·   quem responde leva %d ataduras e fica até o fim" % ServerMission.helper_bandages(WorldState.bandage_carry()))
		for entry: Variant in WorldState.sos_board:
			var mission := MissionCatalog.find(StringName(str(entry.get("mission", ""))))
			if mission == null:
				continue
			add_row({"sos": str(entry.get("key", ""))}, "%s pede socorro" % str(entry.get("caller", "alguém")),
				"%s   ·   sala %d de %d   ·   %d de %d no grupo" % [mission.title, int(entry.get("stage", 1)), mission.rooms,
					int(entry.get("players", 1)), ServerMission.GROUP_MAX],
				"responder", not Net.is_online())
	add_header("MISSÕES   ·   podem ser repetidas")
	for mission: MissionData in MissionCatalog.all():
		var times := Profile.state.mission_count(mission.id)
		add_row({"mission": String(mission.id)}, mission.title,
			"%s   ·   %d salas, %s%s" % [mission.objective, mission.rooms, mission.goal_text(),
				"   ·   cumprida %dx" % times if times > 0 else ""],
			"%d cinzas" % mission.ashes, not Net.is_online())
	_add_spoil_row()


## A linha do espólio da região limpa: apoiar, esperar ou recolher.
func _add_spoil_row() -> void:
	var spoil := WorldState.spoil
	add_header("ESPÓLIO DA REGIÃO LIMPA   ·   %s" % MissionCatalog.REGION_TITLE)
	var pack := "%d cinzas e %d ataduras a cada %d h de região limpa" % [
		ServerRegion.SPOIL_ASHES, ServerRegion.SPOIL_BANDAGES, int(ServerRegion.SPOIL_HOURS)]
	if not bool(spoil.get("eligible", false)):
		add_row({"spoil": "none"}, "Ainda não é sua", "cumpra cada missão da região ao menos uma vez   ·   " + pack, "", true)
	elif not bool(spoil.get("supporting", false)):
		add_row({"spoil": "support"}, "Apoiar esta região", "você só apoia uma região por vez   ·   " + pack, "apoiar")
	elif int(spoil.get("minutes", 1)) <= 0:
		add_row({"spoil": "collect"}, "Espólio pronto", "o próximo só começa a contar depois de recolher   ·   " + pack, "recolher")
	else:
		var minutes := int(spoil.get("minutes", 0))
		var clean := bool(spoil.get("clean", false))
		@warning_ignore("integer_division")
		add_row({"spoil": "wait"}, "Espólio em %d h %02d de região limpa" % [minutes / 60, minutes % 60],
			("a região está limpa: o relógio anda" if clean else "a praga está acima de 30: o relógio está parado") + "   ·   " + pack,
			"", true)


func _choose(row: Dictionary) -> void:
	var id: Dictionary = row["id"]
	if id.has("spoil"):
		Net.request({"do": "region_support", "id": String(MissionCatalog.REGION)} if id["spoil"] == "support"
			else {"do": "spoil_collect"})
		Sfx.play(&"bell", -6.0)
		return
	close()
	if id.has("sos"):
		Net.request({"do": "sos_answer", "key": id["sos"]})
		return
	var mission := MissionCatalog.find(StringName(str(id["mission"])))
	if dialogue != null and not mission.briefing.is_empty():
		var lines: Array[Dictionary] = []
		for text: String in mission.briefing:
			lines.append(DialogueBox.line(&"collector", text))
		dialogue.play(lines)
		await dialogue.finished
	Net.request({"do": "mission_start", "id": String(mission.id)})


func _on_board_changed() -> void:
	if visible:
		refresh()
