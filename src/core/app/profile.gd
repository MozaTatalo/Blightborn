extends Node
## Autoload [code]Profile[/code]: tudo que o jogador guarda entre sessões.
##
## Herói escolhido, classe em uso de cada herói, cinzas guardadas, nível e
## árvore de cada herói (quem mexe neles é o [code]HeroProgress[/code]),
## provisões no alforje e a incursão que foi mais longe. Grava em
## [code]user://profile.json[/code] a cada mudança.

signal changed

const SAVE_PATH := "user://profile.json"

## Cinzas devolvidas por grau de talento ou de habilidade comprado antes de
## existir nível (ver [method _refund_old_purchases]).
const OLD_PURCHASE_REFUND := 15

## Os números e as regras ([AccountState]). Online é o espelho da conta
## que mora no servidor: muda na hora aqui, e a resposta dele vence.
var state := AccountState.new()
## A conta do servidor já chegou nesta sessão: daqui em diante o que está
## em [member state] é dele, e o arquivo local não é mais tocado.
var remote: bool = false

var selected_hero: StringName:
	get:
		return state.selected_hero
## Cinzas guardadas no Refúgio (a moeda do jogo).
var ashes: int:
	get:
		return state.ashes
var best_wave: int:
	get:
		return state.best_wave
var best_kills: int:
	get:
		return state.best_kills
## herói -> { "level", "xp", "ranks": { nó -> grau } }. Lido e escrito pelo
## [code]HeroProgress[/code]; aqui só mora e vai para o disco.
var progress: Dictionary:
	get:
		return state.progress
## Treino ligado: os níveis de habilidade vêm de [member _practice_levels],
## trocados de graça no Pátio de Treino. Nada disso vai para o disco.
var practice: bool = false
var _practice_levels: Dictionary = {}


func _ready() -> void:
	load_from_disk()


# --- Cinzas ---------------------------------------------------------------------

func add_ashes(amount: int) -> void:
	if amount <= 0:
		return
	state.add_ashes(amount)
	_commit()


func can_afford(cost: int) -> bool:
	return ashes >= cost


## Gasta cinzas. Retorna [code]false[/code] se não houver o bastante.
func spend(cost: int) -> bool:
	if not state.spend(cost):
		return false
	_commit()
	return true


# --- Herói e classe -------------------------------------------------------------------

func select_hero(hero_id: StringName) -> void:
	state.select_hero(hero_id)
	Net.request({"do": "hero", "hero": String(hero_id)})
	_commit()


## Classe em uso de [param hero_id] (vazio = a de origem do herói).
func selected_class(hero_id: StringName) -> StringName:
	return state.selected_class(hero_id)


func select_class(hero_id: StringName, class_id: StringName) -> void:
	state.select_class(hero_id, class_id)
	Net.request({"do": "class", "hero": String(hero_id), "class": String(class_id)})
	_commit()


# --- Níveis de habilidade -----------------------------------------------------------

## Nível da habilidade [param skill] (1 = como vem). Vem dos graus do nó dela
## na árvore do herói (ver [code]HeroProgress[/code]).
func skill_level(hero_id: StringName, class_id: StringName, skill: SkillData) -> int:
	if practice:
		# No treino tudo começa no nível máximo: é lá que se vê o golpe completo.
		var key := _skill_key(hero_id, class_id, skill)
		return clampi(int(_practice_levels.get(key, skill.max_level())), 1, skill.max_level())
	var rank := HeroProgress.rank(hero_id, TalentData.skill_node_id(class_id, skill.id))
	return clampi(1 + rank, 1, skill.max_level())


## Nível usado só no treino; não gasta nada nem é gravado.
func set_practice_level(hero_id: StringName, class_id: StringName, skill: SkillData, level: int) -> void:
	_practice_levels[_skill_key(hero_id, class_id, skill)] = clampi(level, 1, skill.max_level())
	changed.emit()


func _skill_key(hero_id: StringName, class_id: StringName, skill: SkillData) -> String:
	return "%s/%s/%s" % [hero_id, class_id, skill.id]


# --- Provisões ----------------------------------------------------------------------

func supply_count(supply_id: StringName) -> int:
	return state.supply_count(supply_id)


func buy_supply(supply: SupplyData) -> bool:
	if not state.buy_supply(supply):
		return false
	Net.request({"do": "supply", "id": String(supply.id)})
	_commit()
	return true


## Tira [param amount] unidades do alforje (até zerar). Devolve quantas saíram.
func take_supply(supply_id: StringName, amount: int) -> int:
	var taken := state.take_supply(supply_id, amount)
	if taken > 0:
		_commit()
	return taken


func return_supply(supply_id: StringName, amount: int) -> void:
	if amount > 0:
		state.return_supply(supply_id, amount)
		_commit()


# --- Equipamento ----------------------------------------------------------------------

## Veste a peça no herói escolhido. Retorna [code]false[/code] se não puder.
func equip(gear_id: StringName) -> bool:
	if not state.equip(selected_hero, gear_id):
		return false
	Net.request({"do": "equip", "hero": String(selected_hero), "item": String(gear_id)})
	_gear_changed()
	return true


func unequip(slot: int) -> bool:
	if not state.unequip(selected_hero, slot):
		return false
	Net.request({"do": "unequip", "hero": String(selected_hero), "slot": slot})
	_gear_changed()
	return true


## Peças de teste na mochila (Pátio de Treino; só no servidor desta máquina).
func add_test_gear() -> void:
	for gear_id: StringName in GearCatalog.TEST_PIECES:
		state.add_gear(gear_id)
	Net.request({"do": "debug_gear"})
	_commit()


## O herói em cena refaz os bônus (o mesmo aviso da árvore).
func _gear_changed() -> void:
	_commit()
	HeroProgress.tree_changed.emit(selected_hero)


# --- Recorde -------------------------------------------------------------------------

func report_run(wave: int, kills: int) -> void:
	if wave > best_wave or (wave == best_wave and kills > best_kills):
		state.best_wave = wave
		state.best_kills = kills
		_commit()


# --- Mapa -----------------------------------------------------------------------------

func has_explored(room_id: StringName) -> bool:
	return room_id == WorldAtlas.REFUGE or state.has_explored(room_id)


## O herói pisou numa sala do mundo: ela passa a aparecer no mapa.
func explore(room_id: StringName) -> void:
	if state.explore(room_id):
		_commit()


# --- Servidor -------------------------------------------------------------------------

## A conta como o servidor a tem agora: passa a valer aqui, sem discussão.
func apply_server(data: Dictionary) -> void:
	var hero := selected_hero
	var level_before := state.level(hero)
	var ranks_before := JSON.stringify([state.entry(hero).get("ranks", {}), state.equipped.get(String(hero), {})])
	remote = true
	state.load_dict(data)
	changed.emit()
	HeroProgress.xp_changed.emit(selected_hero)
	if selected_hero == hero and state.level(hero) > level_before:
		HeroProgress.leveled_up.emit(hero, state.level(hero))
	if selected_hero != hero or JSON.stringify([state.entry(hero).get("ranks", {}), state.equipped.get(String(hero), {})]) != ranks_before:
		HeroProgress.tree_changed.emit(selected_hero)


# --- Disco --------------------------------------------------------------------------

func save_to_disk() -> void:
	# Online a conta mora no servidor; o arquivo local fica como estava.
	if remote or Net.is_server:
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Profile: não consegui gravar %s" % SAVE_PATH)
		return
	file.store_string(JSON.stringify(state.to_dict(), "\t"))


func load_from_disk() -> void:
	var data := read_disk()
	if data.is_empty():
		return
	state.load_dict(data)
	if data.has("refunded"):
		save_to_disk()


## O perfil gravado nesta máquina, já com as cinzas antigas devolvidas
## ({} = não há). O servidor desta máquina usa isto para a primeira conta.
static func read_disk() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not (parsed is Dictionary):
		push_warning("Profile: arquivo de progresso ilegível; começando do zero.")
		return {}
	var data: Dictionary = parsed
	var refund := _refund_old_purchases(data)
	if refund > 0:
		data["ashes"] = int(data.get("ashes", 0)) + refund
		data["refunded"] = true
	data.erase("talents")
	data.erase("skill_levels")
	return data


## Perfil de antes dos níveis: talentos e níveis de habilidade eram comprados
## com cinzas. Devolve quantas cinzas voltam, porque agora os dois vêm da árvore.
static func _refund_old_purchases(data: Dictionary) -> int:
	var grades := 0
	if data.get("talents") is Dictionary:
		for owned: Variant in (data["talents"] as Dictionary).values():
			if owned is Dictionary:
				for rank: Variant in (owned as Dictionary).values():
					grades += int(rank)
	if data.get("skill_levels") is Dictionary:
		for level: Variant in (data["skill_levels"] as Dictionary).values():
			grades += maxi(int(level) - 1, 0)
	return grades * OLD_PURCHASE_REFUND


## Apaga todo o progresso (debug e testes).
func wipe() -> void:
	state = AccountState.new()
	_commit()


## Grava e avisa quem escuta (para quem altera [member progress] por fora).
func commit() -> void:
	_commit()


func _commit() -> void:
	save_to_disk()
	changed.emit()
