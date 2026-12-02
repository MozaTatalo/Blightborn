extends Node
## Autoload [code]Profile[/code]: tudo que o jogador guarda entre sessões.
##
## Herói escolhido, classe em uso de cada herói, cinzas guardadas, talentos
## comprados (por herói), nível de cada habilidade,
## provisões no alforje e a incursão que foi mais longe. Grava em
## [code]user://profile.json[/code] a cada mudança.

signal changed

const SAVE_PATH := "user://profile.json"

var selected_hero: StringName = &"wanderer"
## Cinzas guardadas no Refúgio (a moeda do jogo).
var ashes: int = 0
var best_wave: int = 0
var best_kills: int = 0

## herói -> { talento -> nível }
var _talents: Dictionary = {}
## herói -> classe em uso
var _classes: Dictionary = {}
## "herói/classe/habilidade" -> nível (1 a 3)
var _skill_levels: Dictionary = {}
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


# --- Herói e talentos ---------------------------------------------------------------

func select_hero(hero_id: StringName) -> void:
	selected_hero = hero_id
	_commit()


## Classe em uso de [param hero_id] (vazio = a de origem do herói).
func selected_class(hero_id: StringName) -> StringName:
	return StringName(str(_classes.get(String(hero_id), "")))


func select_class(hero_id: StringName, class_id: StringName) -> void:
	_classes[String(hero_id)] = String(class_id)
	_commit()


func talent_rank(hero_id: StringName, talent_id: StringName) -> int:
	return int((_talents.get(String(hero_id), {}) as Dictionary).get(String(talent_id), 0))


## Preço do próximo nível, ou -1 se já está no máximo.
func talent_cost(hero_id: StringName, talent: TalentData) -> int:
	var rank := talent_rank(hero_id, talent.id)
	return talent.costs[rank] if rank < talent.max_rank() else -1


## O talento exigido antes deste já tem ao menos um nível.
func talent_unlocked(hero_id: StringName, talent: TalentData) -> bool:
	return talent.requires == &"" or talent_rank(hero_id, talent.requires) > 0


## Compra um nível do talento. Retorna [code]false[/code] se não puder.
func buy_talent(hero_id: StringName, talent: TalentData) -> bool:
	var cost := talent_cost(hero_id, talent)
	if cost < 0 or not talent_unlocked(hero_id, talent) or not spend(cost):
		return false
	var owned: Dictionary = _talents.get(String(hero_id), {})
	owned[String(talent.id)] = talent_rank(hero_id, talent.id) + 1
	_talents[String(hero_id)] = owned
	_commit()
	return true


# --- Níveis de habilidade -----------------------------------------------------------

## Nível comprado da habilidade [param skill] (1 = como vem).
func skill_level(hero_id: StringName, class_id: StringName, skill: SkillData) -> int:
	var key := _skill_key(hero_id, class_id, skill)
	if practice:
		# No treino tudo começa no nível máximo: é lá que se vê o golpe completo.
		return clampi(int(_practice_levels.get(key, skill.max_level())), 1, skill.max_level())
	return clampi(int(_skill_levels.get(_skill_key(hero_id, class_id, skill), 1)), 1, skill.max_level())


## Sobe um nível da habilidade pagando em cinzas. Retorna [code]false[/code] se não puder.
func buy_skill_level(hero_id: StringName, class_id: StringName, skill: SkillData) -> bool:
	var current := skill_level(hero_id, class_id, skill)
	var cost := skill.level_cost(current)
	if cost < 0 or not spend(cost):
		return false
	_skill_levels[_skill_key(hero_id, class_id, skill)] = current + 1
	_commit()
	return true


## Nível usado só no treino; não gasta cinzas nem é gravado.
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
		"version": 1,
		"selected_hero": String(selected_hero),
		"ashes": ashes,
		"best_wave": best_wave,
		"best_kills": best_kills,
		"talents": _talents,
		"classes": _classes,
		"supplies": _supplies,
		"skill_levels": _skill_levels,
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
	_talents = data.get("talents", {}) if data.get("talents") is Dictionary else {}
	_classes = data.get("classes", {}) if data.get("classes") is Dictionary else {}
	_supplies = data.get("supplies", {}) if data.get("supplies") is Dictionary else {}
	_skill_levels = data.get("skill_levels", {}) if data.get("skill_levels") is Dictionary else {}
	_rename_class(&"wanderer", "errant", "general")


## Uma classe mudou de id: leva junto a escolha e os níveis já gravados.
func _rename_class(hero_id: StringName, old_id: String, new_id: String) -> void:
	if str(_classes.get(String(hero_id), "")) == old_id:
		_classes[String(hero_id)] = new_id
	var prefix := "%s/%s/" % [hero_id, old_id]
	for key: String in _skill_levels.keys():
		if key.begins_with(prefix):
			_skill_levels["%s/%s/%s" % [hero_id, new_id, key.trim_prefix(prefix)]] = _skill_levels[key]
			_skill_levels.erase(key)


## Apaga todo o progresso (debug e testes).
func wipe() -> void:
	selected_hero = &"wanderer"
	ashes = 0
	best_wave = 0
	best_kills = 0
	_talents = {}
	_classes = {}
	_supplies = {}
	_skill_levels = {}
	_commit()


func _commit() -> void:
	save_to_disk()
	changed.emit()
