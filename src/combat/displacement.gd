class_name Displacement
extends RefCounted
## O que um acerto faz com o corpo do inimigo além do dano: arrasta, puxa,
## junta, empurra longe, ergue, segura no ar, crava no chão ou prende.
## Sem lógica: quem executa são os estados Held e Knockdown do [Enemy].
##
## Vai num [member SkillStrike.displace] (ver os atalhos do [SkillKit]) e
## viaja no [Hitbox]. Cada inimigo tem um [member Enemy.heft] (peso): o
## deslocamento só pega em quem pesa até [member power].
## Desenho em docs/04_Sistemas/Deslocamento de Inimigos.md.

enum Kind {
	## Arrasta: o alvo anda colado à frente de quem bateu enquanto durar.
	CARRY,
	## Puxa o alvo até a frente de quem bateu.
	PULL,
	## Junta: puxa o alvo para o centro do acerto.
	GATHER,
	## Empurra longe: o alvo voa de costas e cai derrubado.
	PUSH,
	## Ergue: lança o alvo para cima; ele cai derrubado (dá para emendar no ar).
	LIFT,
	## Segura no ar: o alvo fica parado onde está, sem cair, e depois despenca.
	HANG,
	## Crava: joga o alvo para baixo; do ar, bate no chão e fica caído.
	SLAM,
	## Prende no chão: o alvo não anda nem bate enquanto durar.
	PIN,
}

## Peso dos inimigos ([member Enemy.heft]).
const LIGHT := 0
const MEDIUM := 1
const HEAVY := 2
const IMMOVABLE := 3

var kind: Kind = Kind.CARRY
## Velocidade (px/s): do arrasto e do puxão (teto), do empurrão, da subida
## ou da descida.
var force: float = 600.0
## Duração (s) de arrastar, puxar, juntar, segurar no ar e prender.
var time: float = 0.3
## Peso máximo que este deslocamento move.
var power: int = MEDIUM
## CARRY e PULL: distância mínima (px) do alvo à frente de quem bateu.
var gap: float = 22.0
## CARRY e PULL: o alvo acompanha também a altura de quem bateu (subidas e mergulhos).
var follow_height: bool = false
## CARRY com [member follow_height]: o alvo vem para a mesma altura de
## quem arrasta (os cortes de uma habilidade no ar têm de pegar nele).
var level: bool = false
## Solto no chão, o alvo fica atordoado em pé por este tempo (s) antes de
## voltar a agir. 0 = volta a perseguir na hora.
var stun: float = 0.0
## PUSH e LIFT: bate na parede e volta, em vez de parar nela.
var bounce: bool = false
## SLAM, PUSH e LIFT: ao bater no chão, quica de volta para cima a esta
## velocidade (px/s), uma vez por malabarismo, e dá para emendar de novo.
## 0 = fica caído. Ver docs/04_Sistemas/Combate Aereo.md.
var floor_bounce: float = 0.0


static func make(move_kind: Kind, move_force: float, move_time: float = 0.0, move_power: int = MEDIUM) -> Displacement:
	var move := Displacement.new()
	move.kind = move_kind
	move.force = move_force
	move.time = move_time
	move.power = move_power
	return move


## Este deslocamento move um inimigo de peso [param heft].
func moves(heft: int) -> bool:
	return heft <= power


## Tipos que tomam o controle do corpo por um tempo (estado Held).
func holds() -> bool:
	return kind in [Kind.CARRY, Kind.PULL, Kind.GATHER, Kind.HANG, Kind.PIN]
