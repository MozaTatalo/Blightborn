extends Node
## Autoload [code]HeroProgress[/code]: nível, experiência e árvore de cada herói.
##
## Matar dá XP, XP sobe o nível, cada nível rende pontos; um grau de um nó da
## árvore ([TalentData]) pede o nível, gasta pontos e é pago em cinzas. As contas estão em [LevelCurve]; os
## números ficam gravados pelo [code]Profile[/code] (seção "progress"). Não
## conhece cenas nem nós: quem mata chama [method grant_xp].
## Desenho em docs/04_Sistemas/Niveis e Arvore de Habilidades.md.

signal xp_changed(hero_id: StringName)
signal leveled_up(hero_id: StringName, level: int)
## Um nó foi comprado ou a árvore foi refeita.
signal tree_changed(hero_id: StringName)

## Por que um nó não pode ser comprado agora (ver [method blocker]).
enum Blocker { NONE, COMPLETE, LEVEL, REQUIRES, POINTS, ASHES }

## Fração das cinzas gastas na árvore que volta ao refazê-la.
const RESPEC_REFUND := 0.5


# --- Nível e XP -----------------------------------------------------------------------

func level(hero_id: StringName) -> int:
	return clampi(int(_entry(hero_id).get("level", 1)), 1, LevelCurve.MAX_LEVEL)


## XP já juntado dentro do nível atual.
func xp(hero_id: StringName) -> int:
	return int(_entry(hero_id).get("xp", 0))


## XP que o nível atual pede (0 no nível máximo).
func xp_needed(hero_id: StringName) -> int:
	return LevelCurve.xp_to_next(level(hero_id))


## Dá XP ao herói escolhido (um abate, uma descoberta).
func grant_xp(amount: int) -> void:
	add_xp(Profile.selected_hero, amount)


## Soma XP a [param hero_id] e sobe quantos níveis couberem.
func add_xp(hero_id: StringName, amount: int) -> void:
	var current := level(hero_id)
	if amount <= 0 or current >= LevelCurve.MAX_LEVEL:
		return
	var entry := _entry(hero_id)
	var pool := xp(hero_id) + amount
	var gained: Array[int] = []
	while current < LevelCurve.MAX_LEVEL and pool >= LevelCurve.xp_to_next(current):
		pool -= LevelCurve.xp_to_next(current)
		current += 1
		gained.append(current)
	entry["level"] = current
	entry["xp"] = pool if current < LevelCurve.MAX_LEVEL else 0
	_store(hero_id, entry)
	xp_changed.emit(hero_id)
	for reached: int in gained:
		leveled_up.emit(hero_id, reached)


## Põe o herói direto em [param new_level] (testes e Pátio de Treino).
func set_level(hero_id: StringName, new_level: int) -> void:
	var entry := _entry(hero_id)
	var before := level(hero_id)
	entry["level"] = clampi(new_level, 1, LevelCurve.MAX_LEVEL)
	entry["xp"] = 0
	_store(hero_id, entry)
	xp_changed.emit(hero_id)
	if int(entry["level"]) > before:
		leveled_up.emit(hero_id, int(entry["level"]))


## Volta o herói ao nível 1 com a árvore vazia (testes).
func reset(hero_id: StringName) -> void:
	Profile.progress.erase(String(hero_id))
	Profile.commit()
	xp_changed.emit(hero_id)
	tree_changed.emit(hero_id)


# --- Árvore ---------------------------------------------------------------------------

## Graus que o herói tem no nó [param node_id].
func rank(hero_id: StringName, node_id: StringName) -> int:
	return int((_entry(hero_id).get("ranks", {}) as Dictionary).get(String(node_id), 0))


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


## Cinzas que voltam se a árvore for refeita agora.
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
	if not Profile.can_afford(node.ash_cost_after(owned)):
		return Blocker.ASHES
	return Blocker.NONE


## Compra um grau do nó. Retorna [code]false[/code] se não puder.
func buy(hero_id: StringName, node: TalentData) -> bool:
	if blocker(hero_id, node) != Blocker.NONE or not Profile.spend(node.ash_cost_after(rank(hero_id, node.id))):
		return false
	var entry := _entry(hero_id)
	var ranks: Dictionary = entry.get("ranks", {})
	ranks[String(node.id)] = rank(hero_id, node.id) + 1
	entry["ranks"] = ranks
	_store(hero_id, entry)
	tree_changed.emit(hero_id)
	return true


## Refaz a árvore: todos os pontos voltam, e parte das cinzas pagas também.
func respec(hero_id: StringName) -> bool:
	if points_spent(hero_id) <= 0:
		return false
	var refund := respec_refund(hero_id)
	_clear_tree(hero_id)
	Profile.add_ashes(refund)
	return true


func _clear_tree(hero_id: StringName) -> void:
	var entry := _entry(hero_id)
	entry["ranks"] = {}
	_store(hero_id, entry)
	tree_changed.emit(hero_id)


# --- Guardado no Profile ----------------------------------------------------------------

func _entry(hero_id: StringName) -> Dictionary:
	var entry: Variant = Profile.progress.get(String(hero_id))
	return entry if entry is Dictionary else {}


func _store(hero_id: StringName, entry: Dictionary) -> void:
	Profile.progress[String(hero_id)] = entry
	Profile.commit()
