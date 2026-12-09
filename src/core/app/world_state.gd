extends Node
## Autoload [code]WorldState[/code]: onde o jogador está no mundo e o estado
## de cada sala (quem morreu, chefe de pé ou caído).
##
## É a única fonte de verdade do mundo. As cenas não decidem nada: a sala
## pergunta aqui quem ainda está vivo antes de povoar e avisa aqui quando
## alguém morre. Hoje tudo roda na mesma máquina; no co-op este papel passa
## para o servidor e os métodos [code]report_*[/code] viram pedidos de
## rede, sem mexer nas salas (ver docs/04_Sistemas/Mundo e Salas.md).
##
## Regras de hoje:
## - inimigos comuns voltam quando o herói descansa no Refúgio ou morre;
## - o chefe é do mundo, não da incursão: caiu, fica caído por
##   [constant BOSS_RESPAWN] segundos de relógio, para quem quer que entre.

signal enemy_killed(room_id: StringName, spawn_id: StringName)
signal boss_defeated(room_id: StringName)
## Um evento de região começou ou acabou (ver [ServerRegion.Event]).
signal region_event_started(kind: int)
signal region_event_ended(kind: int, won: bool)
## A missão em curso acabou ([param ashes]: prêmio de quem a cumpriu).
signal mission_ended(won: bool, ashes: int)
## A missão em curso foi perdida: o que o grupo defendia caiu.
signal mission_failed
## A sala da missão foi limpa: a passagem da frente abriu.
signal gate_opened
## O chefe global da região despertou, ou deixou de estar desperto.
signal global_boss_changed(awake: bool)
## O servidor aceitou o abandono da missão: é voltar ao Refúgio.
signal mission_abandoned
## O jogador apertou a tecla de abandonar uma vez: a tela pede o segundo aperto.
signal abandon_asked
## O mural de Sinais de Socorro mudou.
signal raid_board_changed
## O estado das obras da região mudou.
signal works_changed

## Tempo (s) até um chefe caído se erguer de novo.
const BOSS_RESPAWN := 300.0

## Sala em que o jogador está.
var room_id: StringName = WorldAtlas.REFUGE
## Passagem por onde ele chegou nela ("" = não veio andando: começo de jogo, morte).
var arrival_exit: StringName = &""
## Abates desde que saiu do Refúgio.
var kills: int = 0

## Estado da região, dito pelo servidor (-1 = ainda não chegou ou offline).
## Praga de 0 a 100, faixa (ver [ServerRegion.Band]), tipo de trava e minutos dela.
var plague: int = -1
var plague_band: int = 1
var plague_lock: int = 0
var plague_lock_minutes: int = 0
## Evento de região em curso (ver [ServerRegion.Event]; 0 = nenhum), segundos
## que faltam, abates feitos e a meta.
var region_event: int = 0
var region_event_seconds: int = 0
var region_event_progress: int = 0
var region_event_goal: int = 0
## Missão em que o herói está ("" = nenhuma), como o servidor a conta:
## progresso, meta, Sinal de Socorro aceso e se ele entrou respondendo a um.
var mission_id: StringName = &""
var mission_progress: int = 0
var mission_total: int = 0
var mission_helper: bool = false
## Em que sala da missão o grupo está (1 = a primeira) e se a passagem da
## frente dela já abriu.
var mission_stage: int = 1
var mission_open: bool = false
## Com a passagem aberta: quantos do grupo já estão nela e quantos precisam estar.
var mission_at_gate: int = 0
var mission_group: int = 0
## Final de defesa: vida do que se defende, de 0 a 100 (-1 = não há).
var mission_ward: int = -1
## Sala da missão para onde o servidor mandou ir ("" = nenhuma): o grupo
## passou de sala e este herói vai junto (ver [method follow_mission]).
var mission_wanted: StringName = &""
## O mural do Refúgio: [{ "key", "mission", "caller", "players" }].
var raid_board: Array = []
## O chefe global da região: desperto, minutos até ir embora e vida que lhe resta (%).
var global_boss_awake: bool = false
var global_boss_health: int = 0
## O que o herói acabou de fazer lá fora (morreu, voltou, cumpriu missão...),
## para o Refúgio comentar uma vez ("" = nada de novo). Ver [RefugeTalk.DEEDS].
var last_deed: StringName = &""
## O espólio da região limpa, como o servidor o conta: { "eligible",
## "supporting", "clean", "minutes" } ({} = ainda não chegou).
var spoil: Dictionary = {}
## As obras da região, ditas pelo servidor: [{ "id", "percent", "state"
## (ver [ServerWorks.State]), "minutes" (espera para reerguer) }].
var works: Array = []
## sala -> apelido de quem deu o golpe final no chefe dela.
var boss_slayers: Dictionary[StringName, String] = {}

var _rooms: Dictionary[StringName, RoomState] = {}
## Vida e mana do herói entre uma sala e outra ({} = começa cheio).
var _carry: Dictionary = {}


# --- Viagem ---------------------------------------------------------------------

## Atravessa uma passagem: guarda o estado do herói e troca de sala.
func travel(exit: RoomExit, hero: Hero) -> void:
	if SceneFlow.is_busy():
		return
	var leaving_refuge := room_id == WorldAtlas.REFUGE
	room_id = exit.to_room
	arrival_exit = exit.to_exit
	if room_id == WorldAtlas.REFUGE:
		_carry = {}
		SceneFlow.go_to_lobby(true)
		return
	if leaving_refuge:
		# No Refúgio a mana é de treino: lá fora começa do zero de sempre.
		_carry = {}
		kills = 0
		RunRecord.begin_run(bandage_carry())
	elif hero != null:
		_carry = {"health": hero.health.current_health, "mana": hero.mana.current}
	SceneFlow.go_to_room()


## O servidor chamou para uma missão: sai do Refúgio direto para a sala dela.
func start_mission(id: StringName, room: StringName, entry: StringName, bandages: int) -> void:
	var data := MissionCatalog.find(id)
	var from_fire := data != null and data.fire_room != &"" and room_id == data.fire_room
	if SceneFlow.is_busy() or (room_id != WorldAtlas.REFUGE and not from_fire):
		return
	mission_id = id
	mission_progress = 0
	mission_total = 0
	mission_stage = 1
	mission_open = false
	mission_ward = -1
	mission_wanted = &""
	if from_fire:
		# Desce da fogueira no meio da incursão: a sala leva até a raid
		# ([method follow_mission]) com a vida e o que carrega.
		kills = 0
		mission_wanted = room
		return
	room_id = room
	arrival_exit = entry
	_carry = {}
	kills = 0
	RunRecord.begin_run(bandages)
	SceneFlow.go_to_room()


## O servidor mandou ir para outra sala da missão em curso: o grupo passou
## e leva todos junto. Quem troca de cena é a sala ([method follow_mission]).
func call_to_mission_room(room: StringName) -> void:
	if mission_id != &"":
		mission_wanted = room


## Vai para a sala da missão que o servidor mandou, se há uma e ainda não é
## esta. Devolve [code]true[/code] se a troca começou.
func follow_mission(hero: Hero) -> bool:
	if mission_wanted == &"" or mission_id == &"" or SceneFlow.is_busy():
		return false
	if mission_wanted == room_id:
		mission_wanted = &""
		return false
	room_id = mission_wanted
	mission_wanted = &""
	arrival_exit = MissionRooms.ENTRY
	if hero != null:
		_carry = {"health": hero.health.current_health, "mana": hero.mana.current}
	SceneFlow.go_to_room()
	return true


## A missão como o servidor a conta ({} = fora de missão).
func apply_mission(data: Dictionary) -> void:
	# No Refúgio não há missão: um recado atrasado do servidor não a traz de volta.
	if room_id == WorldAtlas.REFUGE:
		mission_id = &""
		return
	if data.is_empty():
		return
	mission_id = StringName(str(data.get("id", mission_id)))
	mission_progress = int(data.get("progress", 0))
	mission_total = int(data.get("total", 0))
	mission_helper = bool(data.get("helper", false))
	mission_stage = int(data.get("stage", 1))
	mission_open = bool(data.get("open", false))
	mission_ward = int(data.get("ward", -1))
	mission_at_gate = int(data.get("at_gate", 0))
	mission_group = int(data.get("group", 0))


## A missão em curso, ou [code]null[/code].
func mission() -> MissionData:
	return MissionCatalog.find(mission_id) if mission_id != &"" else null


## Anota o que o herói acabou de fazer (o mais recente fica).
func note_deed(deed: StringName) -> void:
	last_deed = deed


## Entrega o último feito e o esquece: o Refúgio comenta uma vez só.
func take_deed() -> StringName:
	var deed := last_deed
	last_deed = &""
	return deed


func set_works(entries: Array) -> void:
	works = entries
	works_changed.emit()


## A obra [param work_id] está de pé.
func work_active(work_id: StringName) -> bool:
	for entry: Variant in works:
		if str(entry.get("id", "")) == String(work_id):
			return int(entry.get("state", 0)) == ServerWorks.State.ACTIVE
	return false


## Ataduras que cada pessoa leva ao sair do Refúgio agora.
func bandage_carry() -> int:
	return SupplyCatalog.BANDAGE_CARRY


## A fogueira do acampamento está acesa (a obra está de pé).
func camp_lit() -> bool:
	return work_active(WorkCatalog.FORWARD_FIRE)


## O herói está num acampamento de fogueira acesa: dali se troca de build.
func at_lit_camp() -> bool:
	return mission_id == &"" and room_id in WorldAtlas.CAMPS and camp_lit()


func set_raid_board(entries: Array) -> void:
	raid_board = entries
	raid_board_changed.emit()


## Os grupos sentados na fogueira da sala [param room] (ver [ServerRaidFires]).
func fire_parties(room: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Variant in raid_board:
		if entry is Dictionary and StringName(str(entry.get("room", ""))) == room:
			out.append(entry)
	return out


## O grupo da fogueira em que o jogador local está sentado ({} = nenhum).
func my_party() -> Dictionary:
	for entry: Variant in raid_board:
		if entry is Dictionary:
			for member: Variant in entry.get("members", []):
				if int(member) == Net.my_id:
					return entry
	return {}


## O herói chegou ao Refúgio com vida: o mundo lá fora se refaz.
func rest() -> void:
	room_id = WorldAtlas.REFUGE
	mission_id = &""
	mission_wanted = &""
	mission_ward = -1
	_carry = {}
	for state: RoomState in _rooms.values():
		state.revive_common()


## O herói morreu: volta ao Refúgio sem ter andado até lá.
func fall() -> void:
	arrival_exit = &""
	rest()


## Monta de novo a sala em que o herói está (trocou de ficha na fogueira do
## acampamento): ele chega de novo pela mesma passagem, de vida cheia.
func reload_room() -> void:
	_carry = {}
	SceneFlow.go_to_room()


## Devolve ao herói a vida e a mana com que ele saiu da sala anterior.
func restore_hero(hero: Hero) -> void:
	if _carry.is_empty():
		return
	hero.health.current_health = clampi(int(_carry["health"]), 1, hero.health.max_health)
	hero.mana.current = clampf(float(_carry["mana"]), 0.0, hero.mana.max_mana)
	hero.mana.changed.emit(hero.mana.current, hero.mana.max_mana)


## O servidor contou o evento da região. Avisa quando um começa ou acaba.
func apply_region_event(kind: int, seconds: int, progress: int, goal: int, last_kind: int, last_won: bool) -> void:
	var before := region_event
	region_event = kind
	region_event_seconds = seconds
	region_event_progress = progress
	region_event_goal = goal
	if kind != 0 and before == 0:
		region_event_started.emit(kind)
	elif kind == 0 and before != 0 and last_kind == before:
		note_deed(&"event_won" if last_won else &"event_lost")
		region_event_ended.emit(before, last_won)


func apply_global_boss(awake: bool, health_percent: int) -> void:
	var before := global_boss_awake
	global_boss_awake = awake
	global_boss_health = health_percent
	if awake != before:
		global_boss_changed.emit(awake)


## O chefe global em uma linha ("" = dorme).
func global_boss_line() -> String:
	if not global_boss_awake:
		return ""
	return "%s despertou · %s · vida %d%%" % [WorldAtlas.GLOBAL_BOSS_TITLE,
		WorldAtlas.build(WorldAtlas.GLOBAL_BOSS_ROOM).title, global_boss_health]


static func event_title(kind: int) -> String:
	return ["", "Surto da Praga", "Noite das Pragas", "Invasão dos Saqueadores"][clampi(kind, 0, 3)]


## O evento em curso em uma linha ("" = nenhum).
func event_line() -> String:
	if region_event == 0:
		return ""
	@warning_ignore("integer_division")
	return "%s · %d/%d abates · %d:%02d" % [event_title(region_event), region_event_progress, region_event_goal,
		region_event_seconds / 60, region_event_seconds % 60]


## A região em uma linha, para a tela ("" = sem servidor).
func plague_line() -> String:
	if plague < 0:
		return ""
	var line := "Praga %d · %s" % [plague, ["Contida", "Disputada", "Tomada"][clampi(plague_band, 0, 2)]]
	if plague_lock != 0 and plague_lock_minutes > 0:
		@warning_ignore("integer_division")
		line += " · %s por %d h %02d" % ["vencida" if plague_lock == 1 else "dominou", plague_lock_minutes / 60, plague_lock_minutes % 60]
	return line


# --- Estado das salas -------------------------------------------------------------

func room_state(id: StringName) -> RoomState:
	if not _rooms.has(id):
		_rooms[id] = RoomState.new()
	return _rooms[id]


func report_kill(id: StringName, spawn_id: StringName) -> void:
	room_state(id).dead[spawn_id] = true
	kills += 1
	enemy_killed.emit(id, spawn_id)


func report_boss_defeated(id: StringName) -> void:
	room_state(id).boss_defeated_at = Time.get_unix_time_from_system()
	note_deed(&"boss")
	kills += 1
	boss_defeated.emit(id)


func boss_alive(id: StringName) -> bool:
	return boss_respawn_left(id) <= 0.0


## Segundos até o chefe da sala se erguer de novo (0 = está de pé).
func boss_respawn_left(id: StringName) -> float:
	var fell := room_state(id).boss_defeated_at
	if fell < 0.0:
		return 0.0
	return maxf(fell + BOSS_RESPAWN - Time.get_unix_time_from_system(), 0.0)


# --- Retrato do mundo (o que um servidor mandaria a quem entra) ---------------------

func snapshot() -> Dictionary:
	var rooms := {}
	for id: StringName in _rooms:
		rooms[String(id)] = _rooms[id].to_dict()
	return {"rooms": rooms}


func apply_snapshot(data: Dictionary) -> void:
	_rooms.clear()
	var rooms: Dictionary = data.get("rooms", {})
	for id: Variant in rooms:
		_rooms[StringName(str(id))] = RoomState.from_dict(rooms[id])
