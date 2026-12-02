extends Node
## Autoload [code]Profile[/code]: tudo que o jogador guarda entre sessões.
##
## Herói escolhido, classe em uso de cada herói, cinzas guardadas, nível e
## árvore de cada herói (quem mexe neles é o [code]HeroProgress[/code]),
## provisões no alforje e a incursão que foi mais longe. Grava em
## [code]user://profile.json[/code] a cada mudança.

signal changed

const SAVE_PATH := "user://profile.json"

var selected_hero: StringName = &"wanderer"
## Cinzas guardadas no Refúgio (a moeda do jogo).
var ashes: int = 0
var best_wave: int = 0
var best_kills: int = 0

## Cinzas devolvidas por grau de talento ou de habilidade comprado antes de
## existir nível (ver [method _refund_old_purchases]).
const OLD_PURCHASE_REFUND := 15

## herói -> { "level", "xp", "ranks": { nó -> grau } }. Lido e escrito pelo
## [code]HeroProgress[/code]; aqui só mora e vai para o disco.
var progress: Dictionary = {}
## herói -> classe em uso
var _classes: Dictionary = {}
## Treino ligado: os níveis de habilidade vêm de [member _practice_levels],
## trocados de graça no Pátio de Treino. Nada disso vai para o disco.
var practice: bool = false
var _practice_levels: Dictionary = {}
## provisão -> quantidade
var _supplies: Dictionary = {}


func _ready() -> void:
	load_from_disk()


# --- Cinzas ---------------------------------------------------------------------

func add_ashes(amount: int) -> void:
	if amount <= 0:
		return
	ashes += amount
	_commit()


func can_afford(cost: int) -> bool:
	return ashes >= cost


## Gasta cinzas. Retorna [code]false[/code] se não houver o bastante.
func spend(cost: int) -> bool:
	if cost > ashes:
		return false
	ashes -= cost
	_commit()
	return true


# --- Herói e classe -------------------------------------------------------------------

func select_hero(hero_id: StringName) -> void:
	selected_hero = hero_id
	_commit()


## Classe em uso de [param hero_id] (vazio = a de origem do herói).
func selected_class(hero_id: StringName) -> StringName:
	return StringName(str(_classes.get(String(hero_id), "")))


func select_class(hero_id: StringName, class_id: StringName) -> void:
	_classes[String(hero_id)] = String(class_id)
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
	return int(_supplies.get(String(supply_id), 0))


func buy_supply(supply: SupplyData) -> bool:
	if supply_count(supply.id) >= supply.max_count or not spend(supply.cost):
		return false
	_supplies[String(supply.id)] = supply_count(supply.id) + 1
	_commit()
	return true


## Tira [param amount] unidades do alforje (até zerar). Devolve quantas saíram.
func take_supply(supply_id: StringName, amount: int) -> int:
	var taken := mini(amount, supply_count(supply_id))
	if taken > 0:
		_supplies[String(supply_id)] = supply_count(supply_id) - taken
		_commit()
	return taken


func return_supply(supply_id: StringName, amount: int) -> void:
	if amount > 0:
		_supplies[String(supply_id)] = supply_count(supply_id) + amount
		_commit()


# --- Recorde -------------------------------------------------------------------------

func report_run(wave: int, kills: int) -> void:
	if wave > best_wave or (wave == best_wave and kills > best_kills):
		best_wave = wave
		best_kills = kills
		_commit()


# --- Disco --------------------------------------------------------------------------

func save_to_disk() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Profile: não consegui gravar %s" % SAVE_PATH)
		return
	file.store_string(JSON.stringify({
		"version": 2,
		"selected_hero": String(selected_hero),
		"ashes": ashes,
		"best_wave": best_wave,
		"best_kills": best_kills,
		"classes": _classes,
		"supplies": _supplies,
		"progress": progress,
	}, "\t"))


func load_from_disk() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not (parsed is Dictionary):
		push_warning("Profile: arquivo de progresso ilegível; começando do zero.")
		return
	var data: Dictionary = parsed
	selected_hero = StringName(str(data.get("selected_hero", "wanderer")))
	ashes = int(data.get("ashes", 0))
	best_wave = int(data.get("best_wave", 0))
	best_kills = int(data.get("best_kills", 0))
	_classes = data.get("classes", {}) if data.get("classes") is Dictionary else {}
	_supplies = data.get("supplies", {}) if data.get("supplies") is Dictionary else {}
	progress = data.get("progress", {}) if data.get("progress") is Dictionary else {}
	if str(_classes.get("wanderer", "")) == "errant":
		_classes["wanderer"] = "general"
	_refund_old_purchases(data)


## Perfil de antes dos níveis: talentos e níveis de habilidade eram comprados
## com cinzas. Devolve as cinzas, porque agora os dois vêm da árvore.
func _refund_old_purchases(data: Dictionary) -> void:
	var grades := 0
	if data.get("talents") is Dictionary:
		for owned: Variant in (data["talents"] as Dictionary).values():
			if owned is Dictionary:
				for rank: Variant in (owned as Dictionary).values():
					grades += int(rank)
	if data.get("skill_levels") is Dictionary:
		for level: Variant in (data["skill_levels"] as Dictionary).values():
			grades += maxi(int(level) - 1, 0)
	if grades > 0:
		ashes += grades * OLD_PURCHASE_REFUND
		save_to_disk()


## Apaga todo o progresso (debug e testes).
func wipe() -> void:
	selected_hero = &"wanderer"
	ashes = 0
	best_wave = 0
	best_kills = 0
	_classes = {}
	_supplies = {}
	progress = {}
	_commit()


## Grava e avisa quem escuta (para quem altera [member progress] por fora).
func commit() -> void:
	_commit()


func _commit() -> void:
	save_to_disk()
	changed.emit()
