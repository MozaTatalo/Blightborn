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

## Botões que valem pelo aperto (entram no [InputBuffer]), com a ação do mapa de teclas.
const PRESS_ACTIONS: Dictionary[StringName, int] = {
	&"jump": JUMP, &"attack": ATTACK, &"dodge": DODGE,
	&"skill_1": SKILL_1, &"skill_2": SKILL_2, &"skill_3": SKILL_3, &"skill_4": SKILL_4,
}
const HELD_ACTIONS: Dictionary[StringName, int] = {
	&"move_down": DOWN, &"move_left": LEFT, &"move_right": RIGHT, &"use_item": ITEM,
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


## A entrada em 24 bits, para viajar pela rede.
func pack() -> int:
	return ((move + 128) << 16) | buttons


static func unpack(packed: int) -> HeroInput:
	var input := HeroInput.new()
	input.move = clampi(((packed >> 16) & 0xFF) - 128, -127, 127)
	input.buttons = packed & 0x7FF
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
