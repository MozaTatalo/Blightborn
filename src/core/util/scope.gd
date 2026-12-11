class_name Scope
extends RefCounted
## Busca por grupo que enxerga só a sala de quem pergunta.
##
## No servidor várias salas vivem na mesma árvore, cada uma no seu
## [SubViewport]; um inimigo da Cisterna não pode perseguir um herói da
## Estrada. No cliente só existe uma sala, e o resultado é o de sempre.
##
## Quem entra num grupo por [method join] entra também num grupo só da sua
## sala, e a busca lê esse grupo direto. Antes ela varria o grupo do servidor
## inteiro e filtrava: cada inimigo, a cada passo, olhava todos os inimigos de
## todas as salas (medido em 2026-12-11: 0,9 ms de 4,5 ms por passo com 8
## salas). Grupos postos direto na cena (sem [method join]) seguem pelo filtro.

## Grupos que têm a versão por sala.
static var _scoped: Dictionary[StringName, bool] = {}


## Põe [param node] no [param group] e no grupo da sala dele. Chamar com o
## nó já dentro da árvore (no [code]_ready[/code] ou depois).
static func join(node: Node, group: StringName) -> void:
	_scoped[group] = true
	node.add_to_group(group)
	if node.is_inside_tree():
		node.add_to_group(_room_group(node.get_viewport(), group))


## Tira [param node] do [param group] e do grupo da sala dele.
static func leave(node: Node, group: StringName) -> void:
	node.remove_from_group(group)
	if node.is_inside_tree():
		node.remove_from_group(_room_group(node.get_viewport(), group))


## Nós do [param group] que estão na mesma sala (viewport) de [param from].
static func nodes(from: Node, group: StringName) -> Array[Node]:
	if not from.is_inside_tree():
		var none: Array[Node] = []
		return none
	var viewport := from.get_viewport()
	if _scoped.has(group):
		return from.get_tree().get_nodes_in_group(_room_group(viewport, group))
	var found: Array[Node] = []
	for node: Node in from.get_tree().get_nodes_in_group(group):
		if node.get_viewport() == viewport:
			found.append(node)
	return found


static func first(from: Node, group: StringName) -> Node:
	var found := nodes(from, group)
	return found[0] if not found.is_empty() else null


## Nome do grupo de [param group] dentro de [param viewport]. Fica guardado
## na própria viewport: montar o nome a cada busca custaria mais que a busca.
static func _room_group(viewport: Viewport, group: StringName) -> StringName:
	var key := StringName("scope_" + group)
	if viewport.has_meta(key):
		return viewport.get_meta(key)
	var made := StringName("%s@%d" % [group, viewport.get_instance_id()])
	viewport.set_meta(key, made)
	return made
