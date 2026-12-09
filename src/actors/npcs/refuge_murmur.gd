class_name RefugeMurmur
extends Node2D
## As vozes do Refúgio: de tempos em tempos um sobrevivente fala, e a frase
## sobe por cima da cabeça dele e some.
##
## Quem está perto do herói para, vira para ele e conta o seu próximo Eco
## (a história do mundo aos pedaços, [method RefugeTalk.echo]); os de longe
## resmungam sobre o estado da região ([method RefugeTalk.murmur]) ou soltam
## um eco. É só clima: não se interage, basta passar perto.

const FONT := preload("res://assets/fonts/GermaniaOne.ttf")
const TEXT := Color(0.80, 0.76, 0.68)
## Segundos entre uma voz e outra.
const GAP := Vector2(7.0, 12.0)
## Quanto (s) uma fala fica na tela: base + por letra.
const SHOWN_BASE := 3.2
const SHOWN_PER_CHAR := 0.045
## Distância (px) em que o sobrevivente fala COM o herói.
const NEAR := 72.0
## Distância (px) em que ainda se lê uma voz de fundo (a tela tem 640; mais longe o texto cortaria na borda).
const EARSHOT := 220.0
## Espera (s) antes de quem acabou de falar com o herói poder falar de novo.
const SAME_AGAIN := 9.0
## Largura (px) do balão de texto e altura dele sobre os pés de quem fala.
const WIDTH := 190.0
const HEAD := 66.0

## Os sobreviventes que falam, e o herói que os ouve.
var speakers: Array[RefugeSurvivor] = []
var hero: Node2D
## Pontos (globais) de onde saem as vozes quando não há sobrevivente.
var spots: Array[Vector2] = []

var _text: String = ""
var _speaker: RefugeSurvivor
var _at: Vector2
var _left: float = 0.0
var _shown: float = 0.0
var _wait: float = 3.0
## Quem falou por último com o herói, e há quanto tempo.
var _last_near: RefugeSurvivor
var _since_near: float = 99.0


func _ready() -> void:
	z_index = 20
	# Lido de longe e no escuro, como o contorno dos pontos de interação.
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat


func _process(delta: float) -> void:
	_since_near += delta
	if _left > 0.0:
		_left -= delta
		queue_redraw()
		return
	_wait -= delta
	var close := _closest()
	# Chegou perto de alguém: ele fala logo, sem esperar a vez.
	if close != null and (close != _last_near or _since_near >= SAME_AGAIN):
		_say(close, RefugeTalk.echo(close.who), true)
		return
	if _wait > 0.0:
		return
	_wait = randf_range(GAP.x, GAP.y)
	var voice := _background_voice()
	if voice != null:
		var line := RefugeTalk.murmur() if randf() < 0.4 else RefugeTalk.echo(voice.who)
		_say(voice, line if line != "" else RefugeTalk.murmur(), false)
	elif not spots.is_empty():
		_speaker = null
		_at = to_local(spots.pick_random())
		_start(RefugeTalk.murmur())


## O sobrevivente ao alcance da voz mais perto do herói (ou [code]null[/code]).
func _closest() -> RefugeSurvivor:
	if not is_instance_valid(hero):
		return null
	var best: RefugeSurvivor = null
	var best_gap := NEAR
	for survivor: RefugeSurvivor in speakers:
		var gap := absf(survivor.global_position.x - hero.global_position.x)
		if is_instance_valid(survivor) and gap < best_gap and absf(survivor.global_position.y - hero.global_position.y) < 40.0:
			best = survivor
			best_gap = gap
	return best


## Um sobrevivente qualquer que o herói consiga ler daqui.
func _background_voice() -> RefugeSurvivor:
	var heard: Array[RefugeSurvivor] = []
	for survivor: RefugeSurvivor in speakers:
		if not is_instance_valid(hero) or absf(survivor.global_position.x - hero.global_position.x) < EARSHOT:
			heard.append(survivor)
	return heard.pick_random() if not heard.is_empty() else null


func _say(survivor: RefugeSurvivor, line: String, to_hero: bool) -> void:
	if to_hero:
		_last_near = survivor
		_since_near = 0.0
	if line == "":
		return
	_speaker = survivor
	_start(line)
	if to_hero:
		survivor.stop_and_face(_shown, hero.global_position.x)
	else:
		survivor.stop_and_face(_shown, survivor.global_position.x)


func _start(line: String) -> void:
	_text = line
	_shown = SHOWN_BASE + line.length() * SHOWN_PER_CHAR if line != "" else 0.0
	_left = _shown
	queue_redraw()


func _draw() -> void:
	if _left <= 0.0 or _text == "":
		return
	if is_instance_valid(_speaker):
		_at = to_local(_speaker.global_position) + Vector2(0.0, -HEAD)
	var alpha := clampf(_left / 0.8, 0.0, 1.0) * clampf((_shown - _left) / 0.4, 0.0, 1.0)
	# O texto cresce para cima: a última linha fica sempre rente à cabeça.
	var block := FONT.get_multiline_string_size(_text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, 10)
	var origin := _at + Vector2(-WIDTH * 0.5, -block.y + FONT.get_ascent(10))
	draw_multiline_string(FONT, origin + Vector2.ONE, _text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, 10, -1, Color(0, 0, 0, alpha * 0.85))
	draw_multiline_string(FONT, origin, _text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, 10, -1, Color(TEXT, alpha))
