class_name HangedState
extends HeroState
## Enforcado: o laço do Carrasco na fase 2 ([member EnemyMove.special]
## &"hang") pega o herói e ele o ergue no ar pela corda, na frente dele.
##
## Pendurado o herói não anda, não pula e não apanha de mais ninguém
## (invulnerável), mas a corda aperta: perde [constant CHOKE] da vida máxima
## por segundo. Saídas:
## - ele mesmo: cada Z é um corte na corda acima da cabeça; com
##   [constant STRANDS] cortes ela arrebenta;
## - um companheiro: cada golpe na corda conta [constant HELP_CUTS] cortes
##   ([method help], chamado pela corda que apanha do Carrasco);
## - batendo no Carrasco até ele largar ([method release]).
## Passados [constant HOLD_MAX] s ninguém soltou: o tranco. Dano pesado e o
## herói vai ao chão ([method Hero.yank_noose]).
##
## O corpo (a colisão) fica no chão, embaixo; quem sobe é o desenho
## ([member Hero.lift]), como no salto das habilidades. Ao sair, o corpo
## é levado até onde o desenho estava e cai de verdade.
##
## msg: { "holder": Enemy } no servidor (quem segura a corda). No cliente o
## servidor põe o herói aqui à força, sem msg: a conta dos próprios cortes é
## igual nos dois lados (mesmas teclas), o resto chega pelo estado oficial.

## Altura do nó (laçada) acima dos pés no desenho do enforcado, e o toco de
## corda desenhado acima dele (tools/art/import_hanged_hero.py).
const NECK_HEIGHT := 63.0
const ROPE_STUB := 6.0
## Altura (px) dos pés acima do chão, pendurado.
const HANG_LIFT := 26.0
## Tempo (s) da subida até [constant HANG_LIFT].
const RISE_TIME := 0.28
## Cortes para a corda arrebentar; um golpe de companheiro vale por quantos.
const STRANDS := 4
const HELP_CUTS := 2
## Intervalo mínimo (s) entre um corte e outro do próprio enforcado, e
## quanto (s) dura a animação do corte.
const CUT_GAP := 0.3
const CUT_TIME := 0.3
## Fração da vida máxima perdida por segundo. O aperto sozinho não mata.
const CHOKE := 0.07
## Tempo máximo (s) pendurado antes do tranco.
const HOLD_MAX := 3.5
## Invulnerável (s) depois de cair solto.
const FREE_MERCY := 0.6

var holder: Enemy
var _elapsed: float = 0.0
var _cuts: int = 0
var _cut_left: float = 0.0
var _choke_carry: float = 0.0
## Como acabou: &"" (ainda pendurado), &"cut" (corda arrebentou),
## &"dropped" (ele largou), &"yank" (o tranco).
var outcome: StringName = &""


func enter(msg: Dictionary = {}) -> void:
	holder = msg.get("holder", null)
	_elapsed = 0.0
	_cuts = 0
	_cut_left = 0.0
	_choke_carry = 0.0
	outcome = &""
	hero.velocity = Vector2.ZERO
	hero.lift_speed = 0.0
	hero.input_buffer.clear()
	hero.hurtbox.set_invulnerable(&"hanged", true)
	if holder != null:
		hero.set_facing(holder.global_position - hero.global_position)
	hero.play_animation(&"hanged")


func exit() -> void:
	hero.hurtbox.set_invulnerable(&"hanged", false)
	# O corpo vai até onde o desenho estava: a queda é de verdade.
	if hero.lift > 0.0:
		var rise := Vector2(0.0, -roundf(hero.lift))
		var hit := hero.move_and_collide(rise, true)
		hero.global_position += hit.get_travel() if hit != null else rise
	hero.lift = 0.0
	hero.lift_speed = 0.0
	if holder != null and is_instance_valid(holder):
		holder.noose_released(hero, outcome)
	holder = null


func physics_update(delta: float) -> void:
	_elapsed += delta
	hero.lift = HANG_LIFT * ease(clampf(_elapsed / RISE_TIME, 0.0, 1.0), 0.5)
	hero.velocity = Vector2.ZERO
	_choke(delta)
	if hero.health.is_dead:
		return
	if _cut_left > 0.0:
		_cut_left -= delta
		if _cut_left <= 0.0:
			hero.play_animation(&"hanged")
	if hero.input_buffer.consume(&"attack") and _cut_left <= CUT_TIME - CUT_GAP:
		_cuts += 1
		_cut_left = CUT_TIME
		hero.play_animation(&"hanged_cut")
		hero.feedback.noose_cut()
		if _cuts >= STRANDS:
			let_go(&"cut")
			return
	if _elapsed >= HOLD_MAX:
		outcome = &"yank"
		hero.yank_noose(holder)


## Um companheiro acertou a corda.
func help(cuts: int = HELP_CUTS) -> void:
	_cuts += cuts
	if _cuts >= STRANDS:
		let_go(&"cut")


## Cortes que faltam para a corda arrebentar (0 a [constant STRANDS]).
func strands_left() -> int:
	return maxi(STRANDS - _cuts, 0)


## Solta o herói: cai de pé, com um instante de piedade.
func let_go(how: StringName) -> void:
	if outcome != &"":
		return
	outcome = how
	hero.grant_mercy(FREE_MERCY)
	transition_to(&"Air")


func _choke(delta: float) -> void:
	# Só quem manda na vida aperta (servidor ou jogo sem rede); o cliente recebe.
	if not hero.gains_mana or hero.health.undying:
		return
	_choke_carry += CHOKE * hero.health.max_health * delta
	if _choke_carry < 1.0:
		return
	var whole := floori(_choke_carry)
	_choke_carry -= whole
	hero.health.current_health = maxi(hero.health.current_health - whole, 1)


func save_state() -> Dictionary:
	return {"elapsed": _elapsed, "cuts": _cuts, "cut_left": _cut_left, "choke": _choke_carry, "outcome": outcome}


func load_state(state: Dictionary) -> void:
	_elapsed = state["elapsed"]
	_cuts = state["cuts"]
	_cut_left = state["cut_left"]
	_choke_carry = state.get("choke", 0.0)
	outcome = state.get("outcome", &"")
