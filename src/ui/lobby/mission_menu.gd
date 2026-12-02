class_name MissionMenu
extends ListMenu
## O mural da Brecha: as missões predefinidas e os Sinais de Socorro acesos.
##
## Escolher uma missão toca a fala fixa dela e pede a missão ao servidor;
## responder a um sinal pede para entrar na missão de outro grupo. Quem
## leva o herói é o servidor ([method WorldState.start_mission]).

## Caixa em que a Coletora dá o recado da missão (opcional).
var dialogue: DialogueBox


func _ready() -> void:
	super()
	WorldState.sos_board_changed.connect(_on_board_changed)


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
				"%s   ·   %d de %d no grupo" % [mission.title, int(entry.get("players", 1)), ServerMission.GROUP_MAX],
				"responder", not Net.is_online())
	add_header("MISSÕES   ·   podem ser repetidas")
	for mission: MissionData in MissionCatalog.all():
		var times := Profile.state.mission_count(mission.id)
		add_row({"mission": String(mission.id)}, mission.title,
			mission.objective + ("   ·   cumprida %dx" % times if times > 0 else ""),
			"%d cinzas" % mission.ashes, not Net.is_online())


func _choose(row: Dictionary) -> void:
	var id: Dictionary = row["id"]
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
