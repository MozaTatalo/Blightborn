class_name SkillSounds
extends RefCounted
## Som dos efeitos das habilidades, tocado pelo próprio efeito quando ele
## aparece na tela ([method StrikeArea._announce]). Assim o som cai sempre no
## mesmo instante do desenho: a Pira nível 2 soa duas vezes, a 3 três, e
## nada toca fora de hora. Cada efeito tem um som fixo (pedido do Italo,
## 2026-12-09: habilidade com som único, sincronizado com o golpe).
##
## Cortes comuns ([code]slash[/code], [code]rising[/code]...) não estão aqui:
## o balanço da lâmina já toca em [method HeroFeedback.swung].

## Efeito -> [som, volume dB, altura, estoura no fim do efeito].
## "Estoura no fim": o efeito fica no ar e o som vem quando ele explode
## ([member SkillStrike.fx_time]).
const SOUNDS: Dictionary[StringName, Array] = {
	&"eruption": [&"fire_eruption", -2.0, 1.0, false],
	&"inferno": [&"fire_inferno", 0.0, 1.0, false],
	&"gold_pyre": [&"fire_eruption", -2.0, 1.15, false],
	&"gold_inferno": [&"fire_inferno", 0.0, 1.1, false],
	&"fire_global": [&"fire_global", 2.0, 1.0, false],
	&"fire_moon": [&"fire_spin", -3.0, 1.0, false],
	&"fire_halfmoon": [&"fire_swirl2", -2.0, 1.0, false],
	&"fire_x": [&"fire_x_burst", -2.0, 1.0, true],
	&"wave": [&"fire_wave2", -2.0, 1.0, false],
	&"fire_wave": [&"fire_wave2", -2.0, 0.95, false],
	# Contrafogo: a corrente de brasa saindo da lâmina (o tranco toca em
	# HeroFeedback.pulled, quando o gancho pega alguém).
	&"fire_backdraft": [&"chain_cast", -3.0, 1.0, false],
	&"fire_grave": [&"grave_burst2", -1.0, 1.0, true],
	# Sete Covas: o estouro que o Italo já aprovou, mais grave.
	&"fire_graves": [&"grave_burst2", 1.0, 0.85, false],
	# Passo de Cinza: o corte de fogo que sobe (sumir toca em HeroFeedback.vanished).
	&"fire_ash_fang": [&"ash_rise", -3.0, 1.0, false],
	# Sons forçados por [member SkillStrike.sound] (sem efeito próprio).
	&"fire_dash": [&"fire_dash", -3.0, 0.92, false],
}
## Corte comum que põe fogo (Meia-Lua, Sete Covas): crepita junto do balanço.
const BURNING_CUT: Array[StringName] = [&"fire_slash", &"fire_rising", &"fire_cleave", &"slash", &"rising", &"cleave",
	&"fire_nick_down", &"fire_nick_up", &"fire_iaido"]
## Vários efeitos iguais no mesmo instante (os seis riscos das Sete Covas
## estourando juntos) tocam uma vez só.
const SAME_SOUND_GAP_MS := 80

static var _last_played: Dictionary = {}  # StringName -> msec


## O efeito [param kind] nasceu em [param node]. [param sound] força outro
## som (o Atiçar usa o som da brasa queimada).
static func announce(node: Node, kind: StringName, fx_time: float, sound: StringName = &"",
		burns: bool = false) -> void:
	var entry: Array = SOUNDS.get(kind, [])
	if entry.is_empty() and burns and kind in BURNING_CUT:
		entry = [&"fire_slash", -5.0, 1.0, false]
	if sound != &"":
		entry = SOUNDS.get(sound, [sound, 0.0, 1.0, false])
	if entry.is_empty():
		return
	if entry[3] and fx_time > 0.0 and node.is_inside_tree():
		node.get_tree().create_timer(fx_time, false).timeout.connect(_play.bind(entry))
	else:
		_play(entry)


static func _play(entry: Array) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(entry[0], -100000)) < SAME_SOUND_GAP_MS:
		return
	_last_played[entry[0]] = now
	Sfx.play(entry[0], entry[1], entry[2])
