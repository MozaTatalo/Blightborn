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
const Blocker = AccountState.Blocker


# --- Nível e XP -----------------------------------------------------------------------

func level(hero_id: StringName) -> int:
	return Profile.state.level(hero_id)


## XP já juntado dentro do nível atual.
func xp(hero_id: StringName) -> int:
	return Profile.state.xp(hero_id)


## XP que o nível atual pede (0 no nível máximo).
func xp_needed(hero_id: StringName) -> int:
	return LevelCurve.xp_to_next(level(hero_id))


## Dá XP ao herói escolhido (um abate, uma descoberta).
func grant_xp(amount: int) -> void:
	add_xp(Profile.selected_hero, amount)


## Soma XP a [param hero_id] e sobe quantos níveis couberem.
func add_xp(hero_id: StringName, amount: int) -> void:
	var gained := Profile.state.add_xp(hero_id, amount)
	Profile.commit()
	xp_changed.emit(hero_id)
	for reached: int in gained:
		leveled_up.emit(hero_id, reached)


## Põe o herói direto em [param new_level] (testes e Pátio de Treino).
func set_level(hero_id: StringName, new_level: int) -> void:
	var before := level(hero_id)
	Profile.state.set_level(hero_id, new_level)
	Net.request({"do": "debug_level", "hero": String(hero_id), "level": new_level})
	Profile.commit()
	xp_changed.emit(hero_id)
	if level(hero_id) > before:
		leveled_up.emit(hero_id, level(hero_id))


## Volta o herói ao nível 1 com a árvore vazia (testes).
func reset(hero_id: StringName) -> void:
	Profile.progress.erase(String(hero_id))
	Net.request({"do": "debug_reset", "hero": String(hero_id)})
	Profile.commit()
	xp_changed.emit(hero_id)
	tree_changed.emit(hero_id)


# --- Árvore ---------------------------------------------------------------------------

## Graus que o herói tem no nó [param node_id].
func rank(hero_id: StringName, node_id: StringName) -> int:
	return Profile.state.rank(hero_id, node_id)


func points_spent(hero_id: StringName) -> int:
	return Profile.state.points_spent(hero_id)


## Cinzas já pagas pelos graus que o herói tem.
func ashes_spent(hero_id: StringName) -> int:
	return Profile.state.ashes_spent(hero_id)


## Cinzas que voltam se a árvore for refeita agora.
func respec_refund(hero_id: StringName) -> int:
	return Profile.state.respec_refund(hero_id)


func points_free(hero_id: StringName) -> int:
	return Profile.state.points_free(hero_id)


## O que impede comprar o próximo grau de [param node] ([constant Blocker.NONE] = pode).
func blocker(hero_id: StringName, node: TalentData) -> AccountState.Blocker:
	return Profile.state.blocker(hero_id, node)


## Compra um grau do nó. Retorna [code]false[/code] se não puder.
func buy(hero_id: StringName, node: TalentData) -> bool:
	if not Profile.state.buy(hero_id, node):
		return false
	Net.request({"do": "buy", "hero": String(hero_id), "node": String(node.id)})
	Profile.commit()
	tree_changed.emit(hero_id)
	return true


## Refaz a árvore: todos os pontos voltam, e parte das cinzas pagas também.
func respec(hero_id: StringName) -> bool:
	if not Profile.state.respec(hero_id):
		return false
	Net.request({"do": "respec", "hero": String(hero_id)})
	Profile.commit()
	tree_changed.emit(hero_id)
	return true
