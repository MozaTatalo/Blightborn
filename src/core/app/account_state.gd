class_name AccountState
extends RefCounted
## O que um jogador guarda entre sessões, e as regras para mexer nisso.
##
## Herói escolhido, classe de cada herói, cinzas, nível e árvore de cada
## herói, provisões. Só dados e contas, nada de nós, sinais ou disco: o
## mesmo código roda no servidor (a conta de verdade, uma por jogador) e no
## cliente (o espelho que as telas leem, [code]Profile[/code] e
## [code]HeroProgress[/code]). Online, o cliente aplica o pedido na hora e o
## servidor responde com a conta como ela ficou; a dele sempre vence.

## Por que um nó não pode ser comprado agora (ver [method blocker]).
enum Blocker { NONE, COMPLETE, LEVEL, REQUIRES, POINTS, ASHES }

## Fração das cinzas gastas na árvore que volta ao refazê-la.
const RESPEC_REFUND := 0.5

var selected_hero: StringName = &"wanderer"
var ashes: int = 0
var best_wave: int = 0
var best_kills: int = 0
## herói -> { "level", "xp", "ranks": { nó -> grau } }
var progress: Dictionary = {}
## herói -> classe em uso
var classes: Dictionary = {}
## provisão -> quantidade
var supplies: Dictionary = {}
## Região que o jogador apoia ("" = nenhuma; só uma por vez). É dela que
## ele recolhe o espólio quando está limpa.
var support_region: String = ""
## Tempo limpo da região (s, contador dela) em que o espólio atual começou a contar.
var spoil_mark: float = 0.0
## Cinzas que já doou às obras da região, somadas.
var works_given: int = 0
## missão -> quantas vezes foi cumprida
var missions: Dictionary = {}
## sala -> true: as salas do mundo em que já pisou (o que o mapa mostra).
var explored: Dictionary = {}
## peça de equipamento -> quantas tem (as vestidas contam).
var gear: Dictionary = {}
## herói -> { casa ([enum GearData.Slot], como texto) -> peça vestida }
var equipped: Dictionary = {}
## Achados do mapa já pegos ([Finds]): id do achado -> tipo.
var found: Dictionary = {}


# --- Cinzas -----------------------------------------------------------------------

func add_ashes(amount: int) -> void:
	if amount > 0:
		ashes += amount


func give_to_works(amount: int) -> void:
	works_given += maxi(amount, 0)


func spend(cost: int) -> bool:
	if cost < 0 or cost > ashes:
		return false
	ashes -= cost
	return true


# --- Herói e classe -----------------------------------------------------------------

## Escolhe o herói, se ele existir.
func select_hero(hero_id: StringName) -> void:
	selected_hero = HeroRoster.find(hero_id).id


## Classe em uso de [param hero_id] (vazio = a de origem do herói).
func selected_class(hero_id: StringName) -> StringName:
	return StringName(str(classes.get(String(hero_id), "")))


func select_class(hero_id: StringName, class_id: StringName) -> void:
	var hero := HeroRoster.find(hero_id)
	classes[String(hero.id)] = String(hero.find_class(class_id).id)


# --- Provisões -----------------------------------------------------------------------

func supply_count(supply_id: StringName) -> int:
	return int(supplies.get(String(supply_id), 0))


func buy_supply(supply: SupplyData) -> bool:
	if supply == null or supply_count(supply.id) >= supply.max_count or not spend(supply.cost):
		return false
	supplies[String(supply.id)] = supply_count(supply.id) + 1
	return true


## Tira [param amount] unidades (até zerar). Devolve quantas saíram.
func take_supply(supply_id: StringName, amount: int) -> int:
	var taken := mini(amount, supply_count(supply_id))
	if taken > 0:
		supplies[String(supply_id)] = supply_count(supply_id) - taken
	return taken


func return_supply(supply_id: StringName, amount: int) -> void:
	if amount > 0:
		supplies[String(supply_id)] = supply_count(supply_id) + amount


# --- Equipamento ----------------------------------------------------------------------

func gear_count(gear_id: StringName) -> int:
	return int(gear.get(String(gear_id), 0))


func add_gear(gear_id: StringName, amount: int = 1) -> void:
	if amount > 0 and GearCatalog.find(gear_id) != null:
		gear[String(gear_id)] = gear_count(gear_id) + amount


## Peça que [param hero_id] veste na casa [param slot] (vazio = nenhuma).
func equipped_in(hero_id: StringName, slot: int) -> StringName:
	var worn: Variant = equipped.get(String(hero_id))
	return StringName(str((worn as Dictionary).get(str(slot), ""))) if worn is Dictionary else &""


## As peças que [param hero_id] veste, na ordem das casas.
func equipped_gear(hero_id: StringName) -> Array[GearData]:
	var pieces: Array[GearData] = []
	for slot: int in GearData.Slot.size():
		var piece := GearCatalog.find(equipped_in(hero_id, slot))
		if piece != null:
			pieces.append(piece)
	return pieces


## Quantas unidades da peça estão soltas na mochila (fora do corpo de todos).
func gear_free(gear_id: StringName) -> int:
	var worn := 0
	for hero_id: Variant in equipped:
		if equipped[hero_id] is Dictionary:
			worn += (equipped[hero_id] as Dictionary).values().count(String(gear_id))
	return gear_count(gear_id) - worn


## Veste a peça na casa dela (a que estava lá volta para a mochila). Peça
## de par (anel, pulseira, brinco) vai na primeira casa livre do par; com as
## duas ocupadas, troca a primeira.
## Retorna [code]false[/code] se não houver uma solta.
func equip(hero_id: StringName, gear_id: StringName) -> bool:
	var piece := GearCatalog.find(gear_id)
	if piece == null or gear_free(gear_id) <= 0:
		return false
	var key := String(HeroRoster.find(hero_id).id)
	var worn: Dictionary = equipped[key] if equipped.get(key) is Dictionary else {}
	var target: int = GearData.pair(piece.slot)[0]
	for slot: int in GearData.pair(piece.slot):
		if not worn.has(str(slot)):
			target = slot
			break
	worn[str(target)] = String(piece.id)
	equipped[key] = worn
	return true


## Tira a peça da casa [param slot]. Retorna [code]false[/code] se estava vazia.
func unequip(hero_id: StringName, slot: int) -> bool:
	if equipped_in(hero_id, slot) == &"":
		return false
	(equipped[String(hero_id)] as Dictionary).erase(str(slot))
	return true


# --- Missões --------------------------------------------------------------------------

## Já cumpriu ao menos uma vez cada missão da região.
func cleared_missions() -> bool:
	for mission: MissionData in MissionCatalog.raids():
		if mission_count(mission.id) <= 0:
			return false
	return true


func mission_count(mission_id: StringName) -> int:
	return int(missions.get(String(mission_id), 0))


func complete_mission(mission_id: StringName) -> void:
	missions[String(mission_id)] = mission_count(mission_id) + 1


# --- Mapa --------------------------------------------------------------------------------

func has_found(find_id: StringName) -> bool:
	return found.has(String(find_id))


## Marca o achado como pego. Devolve [code]false[/code] se já estava.
func mark_found(find_id: StringName, kind: StringName) -> bool:
	if has_found(find_id):
		return false
	found[String(find_id)] = String(kind)
	return true


## Quantos panos de atadura já achou.
func cloth_found() -> int:
	var count := 0
	for kind: Variant in found.values():
		if str(kind) == String(Finds.CLOTH):
			count += 1
	return count


## Ataduras a mais que pode levar do Refúgio (pelos panos achados).
func bandage_bonus() -> int:
	return cloth_found() / Finds.CLOTH_PER_BANDAGE


func has_explored(room_id: StringName) -> bool:
	return explored.has(String(room_id))


## Marca a sala como conhecida. Devolve se ela era nova.
func explore(room_id: StringName) -> bool:
	if has_explored(room_id):
		return false
	explored[String(room_id)] = true
	return true


# --- Nível e XP -----------------------------------------------------------------------

func level(hero_id: StringName) -> int:
	return clampi(int(entry(hero_id).get("level", 1)), 1, LevelCurve.MAX_LEVEL)


## XP já juntado dentro do nível atual.
func xp(hero_id: StringName) -> int:
	return int(entry(hero_id).get("xp", 0))


## Soma XP e sobe quantos níveis couberem. Devolve os níveis alcançados.
func add_xp(hero_id: StringName, amount: int) -> Array[int]:
	var gained: Array[int] = []
	var current := level(hero_id)
	if amount <= 0 or current >= LevelCurve.MAX_LEVEL:
		return gained
	var data := entry(hero_id)
	var pool := xp(hero_id) + amount
	while current < LevelCurve.MAX_LEVEL and pool >= LevelCurve.xp_to_next(current):
		pool -= LevelCurve.xp_to_next(current)
		current += 1
		gained.append(current)
	data["level"] = current
	data["xp"] = pool if current < LevelCurve.MAX_LEVEL else 0
	progress[String(hero_id)] = data
	return gained


func set_level(hero_id: StringName, new_level: int) -> void:
	var data := entry(hero_id)
	data["level"] = clampi(new_level, 1, LevelCurve.MAX_LEVEL)
	data["xp"] = 0
	progress[String(hero_id)] = data


# --- Árvore ---------------------------------------------------------------------------

## Graus que o herói tem no nó [param node_id].
func rank(hero_id: StringName, node_id: StringName) -> int:
	var ranks: Variant = entry(hero_id).get("ranks", {})
	return int((ranks as Dictionary).get(String(node_id), 0)) if ranks is Dictionary else 0


func points_spent(hero_id: StringName) -> int:
	var spent := 0
	for node: TalentData in HeroRoster.find(hero_id).all_nodes():
		for owned: int in mini(rank(hero_id, node.id), node.max_rank()):
			spent += node.costs[owned]
	return spent


## Cinzas já pagas pelos graus que o herói tem.
func ashes_spent(hero_id: StringName) -> int:
	var spent := 0
	for node: TalentData in HeroRoster.find(hero_id).all_nodes():
		for owned: int in mini(rank(hero_id, node.id), node.max_rank()):
			spent += node.ash_cost_after(owned)
	return spent


func respec_refund(hero_id: StringName) -> int:
	return floori(ashes_spent(hero_id) * RESPEC_REFUND)


func points_free(hero_id: StringName) -> int:
	return LevelCurve.points_at(level(hero_id)) - points_spent(hero_id)


## O que impede comprar o próximo grau de [param node] ([constant Blocker.NONE] = pode).
func blocker(hero_id: StringName, node: TalentData) -> Blocker:
	var owned := rank(hero_id, node.id)
	if owned >= node.max_rank():
		return Blocker.COMPLETE
	if node.requires != &"" and rank(hero_id, node.requires) <= 0:
		return Blocker.REQUIRES
	if level(hero_id) < node.level_after(owned):
		return Blocker.LEVEL
	if points_free(hero_id) < node.cost_after(owned):
		return Blocker.POINTS
	if ashes < node.ash_cost_after(owned):
		return Blocker.ASHES
	return Blocker.NONE


## Compra um grau do nó. Retorna [code]false[/code] se não puder.
func buy(hero_id: StringName, node: TalentData) -> bool:
	if node == null or blocker(hero_id, node) != Blocker.NONE or not spend(node.ash_cost_after(rank(hero_id, node.id))):
		return false
	var data := entry(hero_id)
	var ranks: Dictionary = data.get("ranks", {})
	ranks[String(node.id)] = rank(hero_id, node.id) + 1
	data["ranks"] = ranks
	progress[String(hero_id)] = data
	return true


## Refaz a árvore: todos os pontos voltam, e parte das cinzas pagas também.
func respec(hero_id: StringName) -> bool:
	if points_spent(hero_id) <= 0:
		return false
	var refund := respec_refund(hero_id)
	var data := entry(hero_id)
	data["ranks"] = {}
	progress[String(hero_id)] = data
	add_ashes(refund)
	return true


## O nó [param node_id] da árvore de [param hero_id], ou [code]null[/code].
static func find_node(hero_id: StringName, node_id: StringName) -> TalentData:
	for node: TalentData in HeroRoster.find(hero_id).all_nodes():
		if node.id == node_id:
			return node
	return null


func entry(hero_id: StringName) -> Dictionary:
	var data: Variant = progress.get(String(hero_id))
	return data if data is Dictionary else {}


# --- Dicionário (disco e rede) -------------------------------------------------------

func to_dict() -> Dictionary:
	return {
		"version": 2,
		"selected_hero": String(selected_hero),
		"ashes": ashes,
		"best_wave": best_wave,
		"best_kills": best_kills,
		"classes": classes,
		"supplies": supplies,
		"missions": missions,
		"explored": explored,
		"found": found,
		"gear": gear,
		"equipped": equipped,
		"works_given": works_given,
		"support_region": support_region,
		"spoil_mark": spoil_mark,
		"progress": progress,
	}


func load_dict(data: Dictionary) -> void:
	selected_hero = HeroRoster.find(StringName(str(data.get("selected_hero", "wanderer")))).id
	ashes = maxi(int(data.get("ashes", 0)), 0)
	best_wave = int(data.get("best_wave", 0))
	best_kills = int(data.get("best_kills", 0))
	classes = data.get("classes", {}) if data.get("classes") is Dictionary else {}
	supplies = data.get("supplies", {}) if data.get("supplies") is Dictionary else {}
	support_region = str(data.get("support_region", ""))
	spoil_mark = float(data.get("spoil_mark", 0.0))
	works_given = int(data.get("works_given", 0))
	missions = data.get("missions", {}) if data.get("missions") is Dictionary else {}
	explored = data.get("explored", {}) if data.get("explored") is Dictionary else {}
	found = data.get("found", {}) if data.get("found") is Dictionary else {}
	gear = data.get("gear", {}) if data.get("gear") is Dictionary else {}
	equipped = data.get("equipped", {}) if data.get("equipped") is Dictionary else {}
	progress = data.get("progress", {}) if data.get("progress") is Dictionary else {}
	if str(classes.get("wanderer", "")) == "errant":
		classes["wanderer"] = "general"
