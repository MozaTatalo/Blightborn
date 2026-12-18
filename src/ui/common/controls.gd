class_name Controls
extends RefCounted
## Nomes das teclas para mostrar na tela, lidos do mapa de entrada. Trocar
## uma tecla (no projeto ou pelo jogador, na tela de controles) atualiza as
## dicas sozinho: nenhuma tela escreve o nome de tecla à mão.

const ARROWS := {KEY_LEFT: "←", KEY_RIGHT: "→", KEY_UP: "↑", KEY_DOWN: "↓"}
const SKILLS: Array[StringName] = [&"skill_1", &"skill_2", &"skill_3", &"skill_4"]


## Nome da primeira tecla ligada a [param action] ("Z", "Espaço", "↑"...).
static func key(action: StringName) -> String:
	for event: InputEvent in InputMap.action_get_events(action):
		var pressed := event as InputEventKey
		if pressed == null:
			continue
		return key_name(pressed.physical_keycode if pressed.physical_keycode != KEY_NONE else pressed.keycode)
	return "?"


## Nome de uma tecla para a tela.
static func key_name(code: Key) -> String:
	if ARROWS.has(code):
		return ARROWS[code]
	if code == KEY_SPACE:
		return "Espaço"
	return OS.get_keycode_string(code)


## Tecla da habilidade na casa [param slot] (0 a 3).
static func skill_key(slot: int) -> String:
	return key(SKILLS[slot])


## Linha de dicas do combate e da exploração, com as teclas atuais.
static func hint(with_item: bool) -> String:
	var parts: Array[String] = [
		"%s %s mover" % [key(&"move_left"), key(&"move_right")],
		"%s %s pular" % [key(&"move_up"), key(&"jump")],
		"%s fraco (com %s %s: golpe para cima/baixo)" % [key(&"attack"), key(&"move_up"), key(&"move_down")],
		"%s forte" % key(&"heavy"),
		"%s esquivar" % key(&"dodge"),
		"%s habilidades" % " ".join(SKILLS.map(func(action: StringName) -> String: return key(action))),
	]
	if with_item:
		parts.append("%s atadura" % key(&"use_item"))
	parts.append("%s interagir" % key(&"interact"))
	return "   ·   ".join(parts)
