class_name HeroInput
extends RefCounted
## A entrada do herói num passo de física: direcional e botões segurados.
##
## É a única coisa que o herói sabe sobre o jogador. Hoje ela vem do teclado
## ou do controle ([method from_device]); online, o cliente manda este mesmo
## pacote ao servidor ([method pack]) e o servidor move o herói com ele. Por
## isso o herói e os estados nunca leem [Input] direto.
##
## Ver docs/04_Sistemas/Arquitetura Online.md.

const JUMP := 1
const ATTACK := 2
const DODGE := 4
const DOWN := 8
const SKILL_1 := 16
const SKILL_2 := 32
const SKILL_3 := 64
const SKILL_4 := 128
## Direcional como botão (para os dois toques da corrida); a intensidade vai em [member move].
const LEFT := 256
const RIGHT := 512
## Usar a provisão de mão (atadura). Quem trata é o dono da incursão, não o herói.
const ITEM := 1024

## Gestos (teclas 1 a 5). Viajam como botão: o servidor e os outros veem o mesmo gesto.
const EMOTE_1 := 2048
const EMOTE_2 := 4096
const EMOTE_3 := 8192
const EMOTE_4 := 16384
const EMOTE_5 := 32768
## "Cima" como direcional (segurar ao atacar: corte que sobe; escada). O pulo tem o botão dele.
const UP := 65536
## Golpe forte (botão próprio, V de fábrica). Sozinho, no meio do combo e no
## ar cada um sai diferente (ver docs/04_Sistemas/Combate Aereo.md).
const HEAVY := 131072

## Botões que valem pelo aperto (entram no [InputBuffer]), com a ação do mapa de teclas.
const PRESS_ACTIONS: Dictionary[StringName, int] = {
	&"jump": JUMP, &"attack": ATTACK, &"heavy": HEAVY, &"dodge": DODGE,
	&"skill_1": SKILL_1, &"skill_2": SKILL_2, &"skill_3": SKILL_3, &"skill_4": SKILL_4,
	&"emote_1": EMOTE_1, &"emote_2": EMOTE_2, &"emote_3": EMOTE_3, &"emote_4": EMOTE_4, &"emote_5": EMOTE_5,
}
const HELD_ACTIONS: Dictionary[StringName, int] = {
	&"move_up": UP, &"move_down": DOWN, &"move_left": LEFT, &"move_right": RIGHT, &"use_item": ITEM,
}

const _MOVE_STEPS := 127.0

## Direcional para os lados, de -127 (esquerda) a 127 (direita).
var move: int = 0
## Botões segurados neste passo (soma das constantes acima).
var buttons: int = 0


## Direcional de -1 a 1.
func axis() -> float:
	return move / _MOVE_STEPS


func held(button: int) -> bool:
	return buttons & button != 0


## A entrada em 32 bits (8 do direcional, 24 de botões), para viajar pela rede.
func pack() -> int:
	return ((move + 128) << 24) | buttons


static func unpack(packed: int) -> HeroInput:
	var input := HeroInput.new()
	input.move = clampi(((packed >> 24) & 0xFF) - 128, -127, 127)
	input.buttons = packed & 0xFFFFFF
	return input


## Lê o teclado ou o controle agora.
static func from_device() -> HeroInput:
	var input := HeroInput.new()
	input.move = roundi(Input.get_axis(&"move_left", &"move_right") * _MOVE_STEPS)
	for action: StringName in PRESS_ACTIONS:
		if Input.is_action_pressed(action):
			input.buttons |= PRESS_ACTIONS[action]
	for action: StringName in HELD_ACTIONS:
		if Input.is_action_pressed(action):
			input.buttons |= HELD_ACTIONS[action]
	return input
