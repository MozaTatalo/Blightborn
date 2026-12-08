class_name SignatureGauge
extends RefCounted
## O recurso próprio do herói ([SignatureData]), o "Z segurado" que o queima
## e o bônus das queimas.
##
## Sem nó e sem relógio próprio: o [Hero] chama [method tick] uma vez por passo
## com o botão de ataque, avisa os acertos com [method heat] e pergunta
## [method wants_fire]. Tudo cabe em [method save_state], para a predição da
## rede refazer passos. Na rede quem soma a carga é o servidor (como a mana);
## a queima e o bônus são previstos na hora.

## Mudou a carga, as queimas ou o tempo do bônus (para a HUD).
signal changed

var data: SignatureData
## Casas liberadas (Italo, 2026-12-08: o herói já nasce com a assinatura e
## 1 casa; os 2 graus do nó da árvore liberam a 2ª e a 3ª). -1 = todas (sem
## árvore: testes, Modo Deus). Ver [method Hero.refresh_signature_slots].
var unlocked: int = -1
## Carga da casa que está enchendo agora (0 a 1). As casas enchem uma de cada
## vez: a casa [member burned] enche; as de antes já estão queimadas (acesas).
var charge: float = 0.0
## Cargas queimadas que ainda valem bônus, e o tempo (s) que o bônus ainda dura.
var burned: int = 0
var burn_left: float = 0.0
## Segundos desde o último acerto que aqueceu.
var _since_heat: float = 0.0
## Segundos com o ataque segurado, e se este aperto já soltou a assinatura.
var _held: float = 0.0
var _fired_this_hold: bool = false
## Brilho rápido da casa da vez (s que faltam), quando ganha carga de uma vez
## (esquiva perfeita). Só visual, fora do estado da rede.
var flash_left: float = 0.0
## Tempo do brilho.
const FLASH_TIME := 0.4


func setup(signature: SignatureData) -> void:
	data = signature
	charge = 0.0
	burned = 0
	burn_left = 0.0
	changed.emit()


func is_active() -> bool:
	return data != null and not data.tiers.is_empty() and max_charge() > 0


## Casas que existem agora: as da ficha, até o que a árvore liberou.
func max_charge() -> int:
	if data == null:
		return 0
	return data.max_charge if unlocked < 0 else mini(data.max_charge, unlocked)


## Muda as casas liberadas; o que passou do novo teto se perde.
func set_unlocked(slots: int) -> void:
	if slots == unlocked:
		return
	unlocked = slots
	burned = mini(burned, max_charge())
	charge = clampf(charge, 0.0, cap())
	changed.emit()


## Quanto cabe na casa que enche: 1, ou 0 com todas queimadas.
func cap() -> float:
	return 1.0 if burned < max_charge() else 0.0


func set_charge(value: float) -> void:
	var clamped := clampf(value, 0.0, cap())
	var moved := not is_equal_approx(clamped, charge)
	charge = clamped
	if moved:
		changed.emit()


## Um passo: conta o tempo segurando o ataque, esfria quem parou de bater e
## apaga o bônus das queimas quando o tempo dele acaba.
func tick(delta: float, attack_held: bool) -> void:
	if not is_active():
		return
	if attack_held:
		_held += delta
	else:
		_held = 0.0
		_fired_this_hold = false
	flash_left = maxf(flash_left - delta, 0.0)
	_since_heat += delta
	if charge > 0.0 and _since_heat > data.cool_delay:
		set_charge(charge - data.cool_rate * delta)
	if burned > 0:
		burn_left -= delta
		if burn_left <= 0.0:
			burned = 0
			burn_left = 0.0
		changed.emit()


## Um golpe do combo acertou: [param finisher] é o fecho. Com [param gain]
## falso só reinicia a espera para esfriar (o cliente online: a carga quem
## soma é o servidor; ver [member Hero.gains_mana]).
func heat(finisher: bool, gain: bool = true) -> void:
	if not is_active():
		return
	_since_heat = 0.0
	# Bater mantém vivo o bônus das casas queimadas.
	if burned > 0:
		burn_left = data.burn_time
	if gain:
		set_charge(charge + (data.finisher_gain if finisher else data.hit_gain))


## Ganho avulso de [param amount] na casa da vez (esquiva perfeita: meia
## brasa). Conta como acerto para o esfriar e para manter o bônus vivo. Com
## [param gain] falso só refaz a espera (cliente online; quem soma é o
## servidor).
func bonus(amount: float, gain: bool = true) -> void:
	if not is_active():
		return
	_since_heat = 0.0
	if burned > 0:
		burn_left = data.burn_time
	if gain:
		set_charge(charge + amount)


## Pisca a casa da vez na HUD.
func flash() -> void:
	flash_left = FLASH_TIME
	changed.emit()


## A casa que enche está cheia e pronta para queimar (1) ou não (0).
func whole() -> int:
	return 1 if charge >= 0.999 and burned < max_charge() else 0


## O ataque está segurado há tempo bastante, este aperto ainda não soltou
## nada e há pelo menos uma carga inteira.
func wants_fire() -> bool:
	return is_active() and not _fired_this_hold and _held >= data.hold_time and whole() >= 1


## Queima 1 carga: soma uma queima ao bônus (até o máximo), renova o tempo
## dele e devolve a batida desta queima.
func fire() -> SkillData:
	if whole() < 1:
		return null
	_fired_this_hold = true
	burned = mini(burned + 1, max_charge())
	burn_left = data.burn_time
	# A próxima casa começa vazia.
	charge = 0.0
	changed.emit()
	return data.tier(burned)


## Dano multiplicado pelo bônus das queimas.
func damage_mult() -> float:
	return 1.0 + (burned * data.burn_bonus if data != null else 0.0)


## Todas as cargas queimadas e a habilidade da casa [param slot] desperta.
func awakens(slot: int) -> bool:
	return is_active() and data.awakened != null and slot == data.awakened_slot and burned >= max_charge()


## A habilidade despertada saiu: o bônus é consumido.
func consume_burn() -> void:
	burned = 0
	burn_left = 0.0
	changed.emit()


func save_state() -> Dictionary:
	return {"charge": charge, "burned": burned, "burn_left": burn_left, "since": _since_heat,
		"held": _held, "fired": _fired_this_hold}


func load_state(state: Dictionary) -> void:
	charge = state.get("charge", 0.0)
	burned = state.get("burned", 0)
	burn_left = state.get("burn_left", 0.0)
	_since_heat = state.get("since", 0.0)
	_held = state.get("held", 0.0)
	_fired_this_hold = state.get("fired", false)
	changed.emit()
