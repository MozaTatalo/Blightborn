class_name IntroGuide
extends Node2D
## O guia da introdução (premissa do Italo, 2026-12-06): alguém que já
## estava aqui fora e acompanha o herói da Pilha até o portão do Refúgio.
##
## PROVISÓRIO: quem cria o guia de verdade (nome, aparência, voz) é o Italo.
## Por enquanto é só um vulto (a folha de um sobrevivente pintada quase de
## preto) e as falas abaixo, que ele vai reescrever. Para trocar o desenho,
## basta mudar [constant SHEET]; para trocar as falas, [constant LINES].
##
## Ele fica parado no ponto da sala ([member RoomLayout.guide]), vira para o
## herói e, quando o herói chega perto, fala as linhas uma de cada vez, em
## letreiro na própria cena (como as dicas, sem caixa de diálogo). Só enfeite
## do cliente: não passa pela rede.

const SHEET := "res://assets/sprites/npcs/survivor_elder"
## O vulto: a folha quase toda apagada, só a silhueta.
const SILHOUETTE := Color(0.3, 0.27, 0.32)

## FALAS PROVISÓRIAS, uma lista por sala. O Italo reescreve. A introdução é
## a mesma para todos os heróis: nada de citar um herói, arma ou elemento.
const LINES: Dictionary[StringName, PackedStringArray] = {
	&"pile": [
		"Mais um que a pilha devolveu.",
		"Não lembra de nada, né? Ninguém lembra.",
		"Vem. Aqui fora a noite não perdoa.",
	],
	&"road": [
		"Treina nesses aí. Eles não reclamam mais.",
		"Os que andam brilham antes de bater. Sai da frente.",
		"Lá embaixo tem um. Cai em cima dele.",
	],
	&"gate": [
		"Todo mundo que volta da pilha traz alguma coisa por dentro.",
		"Bate até juntar. Depois segura o golpe e solta.",
		"Lá dentro tem fogo e gente. Não pergunta muito.",
	],
}

const FONT := preload("res://assets/fonts/GermaniaOne.ttf")
const SIZE := 17
const INK := Color(0.86, 0.84, 0.92)
const SHADOW := Color(0.04, 0.03, 0.05, 0.9)
## Distância (px) em que ele começa a falar.
const NEAR := 230.0
## Tempo (s) de cada fala na tela.
const LINE_TIME := 3.6
const FADE := 0.35

var lines: PackedStringArray = []
var _body: RefugeSurvivor
var _text: Node2D
var _hero: Node2D
var _line: int = -1
var _time: float = 0.0


static func make(data: Dictionary) -> IntroGuide:
	var guide := IntroGuide.new()
	guide.name = "IntroGuide"
	guide.position = data["at"]
	guide.lines = LINES.get(data["lines"], PackedStringArray())
	return guide


func _ready() -> void:
	z_index = -2
	_body = RefugeSurvivor.make(&"elder", Vector2.ZERO, Vector2.ZERO)
	_body.sheet_path = SHEET
	_body.self_modulate = SILHOUETTE
	_body.modulate = SILHOUETTE
	add_child(_body)
	_text = Node2D.new()
	_text.z_index = 4
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_text.material = mat
	_text.draw.connect(_draw_line)
	add_child(_text)


func _process(delta: float) -> void:
	if _hero == null or not is_instance_valid(_hero):
		_hero = get_tree().get_first_node_in_group(&"hero") as Node2D
		return
	var gap := _hero.global_position.x - global_position.x
	_body.rest_facing = Vector2(signf(gap) if gap != 0.0 else -1.0, 0.0)
	_body._facing = _body.rest_facing
	if _line < 0:
		if absf(gap) <= NEAR and not lines.is_empty():
			_line = 0
			_time = 0.0
	elif _line < lines.size():
		_time += delta
		if _time >= LINE_TIME and _line < lines.size() - 1:
			_line += 1
			_time = 0.0
	_text.queue_redraw()


## A fala da vez, centrada em cima da cabeça. A última fica na tela
## enquanto o herói está por perto.
func _draw_line() -> void:
	if _line < 0 or _line >= lines.size():
		return
	var alpha := clampf(_time / FADE, 0.0, 1.0)
	if _line < lines.size() - 1:
		alpha = minf(alpha, clampf((LINE_TIME - _time) / FADE, 0.0, 1.0))
	elif _hero != null and absf(_hero.global_position.x - global_position.x) > NEAR * 1.6:
		alpha *= 0.3
	var text := lines[_line]
	var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
	var at := Vector2(-width * 0.5, -76.0)
	_text.draw_string(FONT, at + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Color(SHADOW, SHADOW.a * alpha))
	_text.draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Color(INK, alpha))
