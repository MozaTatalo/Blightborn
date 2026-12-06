class_name RaidFireMenu
extends ListMenu
## A fogueira da raid (decisão do Italo, 2026-12-05): quem senta nela acende
## um grupo ou entra num que já está ali; quem acendeu manda descer, e todos
## os que ainda estão sentados vão juntos para a raid. Quem levanta, sai da
## sala ou cai do jogo sai do grupo.
##
## Quem guarda os grupos é o servidor ([ServerRaidFires]); aqui só se mostra
## o que ele manda ([member WorldState.raid_board]) e se pede.

## A raid desta fogueira.
var mission: MissionData
## Sala em que a fogueira está.
var room_id: StringName


func _ready() -> void:
	super()
	WorldState.raid_board_changed.connect(_on_board_changed)
	Profile.changed.connect(_on_board_changed)


func _build() -> void:
	title = mission.title.to_upper()
	subtitle = "%s   ·   grupo até %d   ·   desce-se com o que se carrega" % [mission.goal_text(),
		ServerMission.GROUP_MAX]
	if not Net.is_online():
		add_row({"none": true}, "Sem conexão", "a fogueira só junta gente com o jogo ligado ao servidor", "", true)
		return
	if not mission.unlocked(Profile.state):
		var before := MissionCatalog.find(mission.after)
		add_row({"none": true}, "Trancada", "cumpra antes %s" % (before.title if before != null else "a raid anterior"),
			"", true)
		return
	var mine := WorldState.my_party()
	if mine.is_empty():
		add_row({"do": "create"}, "Acender um grupo", "você senta e espera quem quiser vir junto", "sentar")
		var parties := WorldState.fire_parties(room_id)
		if not parties.is_empty():
			add_header("GRUPOS NA FOGUEIRA")
		for party: Dictionary in parties:
			var nicks: Array = party.get("nicks", [])
			var full := nicks.size() >= ServerMission.GROUP_MAX
			add_row({"do": "join", "key": str(party.get("key", ""))}, "Grupo de %s" % str(nicks[0] if not nicks.is_empty() else "?"),
				"%d de %d   ·   %s" % [nicks.size(), ServerMission.GROUP_MAX, ", ".join(PackedStringArray(nicks))],
				"cheio" if full else "sentar", full)
		return
	var nicks: Array = mine.get("nicks", [])
	var leading := int(mine.get("leader", -1)) == Net.my_id
	add_header("SEU GRUPO   ·   %d de %d" % [nicks.size(), ServerMission.GROUP_MAX])
	for index: int in nicks.size():
		add_row({"none": true}, str(nicks[index]), "acendeu o grupo" if index == 0 else "sentado", "", true)
	if leading:
		add_row({"do": "go"}, "Descer para a raid", "todos que estão sentados vão junto", "descer")
	else:
		add_row({"none": true}, "Esperando %s mandar descer" % str(nicks[0] if not nicks.is_empty() else "o líder"),
			"", "", true)
	add_row({"do": "leave"}, "Levantar", "sai do grupo", "levantar")


func _choose(row: Dictionary) -> void:
	var id: Dictionary = row["id"]
	match str(id.get("do", "")):
		"create":
			Net.request({"do": "raid_create", "id": String(mission.id)})
			_sit()
		"join":
			Net.request({"do": "raid_join", "key": str(id.get("key", ""))})
			_sit()
		"go":
			Net.request({"do": "raid_go"})
			Sfx.play(&"bell", -4.0)
			close()
		"leave":
			Net.request({"do": "raid_leave"})
			if hero != null and hero.is_emoting(&"rest"):
				hero.request_emote(&"rest")


## Senta à volta do fogo (o gesto de descansar), se já não estiver sentado.
func _sit() -> void:
	if hero != null and not hero.is_emoting(&"rest"):
		hero.request_emote(&"rest")


func _on_board_changed() -> void:
	if visible:
		refresh()
