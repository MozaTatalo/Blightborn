class_name Scope
extends RefCounted
## Busca por grupo que enxerga só a sala de quem pergunta.
##
## No servidor várias salas vivem na mesma árvore, cada uma no seu
## [SubViewport]; um inimigo da Cisterna não pode perseguir um herói da
## Estrada. No cliente só existe uma sala, e o resultado é o de sempre.


## Nós do [param group] que estão na mesma sala (viewport) de [param from].
static func nodes(from: Node, group: StringName) -> Array[Node]:
	var found: Array[Node] = []
	if not from.is_inside_tree():
		return found
	var viewport := from.get_viewport()
	for node: Node in from.get_tree().get_nodes_in_group(group):
		if node.get_viewport() == viewport:
			found.append(node)
	return found


static func first(from: Node, group: StringName) -> Node:
	var found := nodes(from, group)
	return found[0] if not found.is_empty() else null
