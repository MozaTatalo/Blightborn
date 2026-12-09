extends Node
## Autoload [code]RunRecord[/code]: a incursão em andamento e o resultado da última.
##
## Guarda o que o herói carrega enquanto está na arena (cinzas recolhidas,
## ataduras, provisões gastas) e fecha a conta no fim: quem volta vivo pela
## Brecha guarda tudo no [code]Profile[/code]; quem morre perde. Só números,
## nada de nós, então sobrevive à troca de cena.

signal carried_changed
signal run_finished

## Há uma incursão em andamento.
var in_run: bool = false
## Cinzas recolhidas nesta incursão (ainda não guardadas).
var carried_ashes: int = 0
## Ataduras levadas para a arena.
var bandages: int = 0
## Provisões gastas ao atravessar (valem pela incursão).
var active_supplies: Array[StringName] = []

## Quantas incursões terminaram nesta sessão.
var runs: int = 0
var last_wave: int = 0
var last_kills: int = 0
var last_survived: bool = false
## Cinzas que chegaram ao Refúgio na última incursão.
var last_ashes_kept: int = 0
var last_ashes_lost: int = 0
## Ataduras que ficaram para trás na última incursão (só quem morre perde).
var last_bandages_lost: int = 0
## Provisões da incursão que se foram junto na última morte (ex.: a vela votiva).
var last_supplies_lost: Array[StringName] = []

var _ash_fraction: float = 0.0


## Começa uma incursão: tira do estoque o que vai junto (ataduras contadas
## por pessoa, até [param bandage_limit]).
func begin_run(bandage_limit: int = SupplyCatalog.BANDAGE_CARRY) -> void:
	in_run = true
	carried_ashes = 0
	_ash_fraction = 0.0
	active_supplies.clear()
	for supply: SupplyData in SupplyCatalog.all():
		if supply.kind == SupplyData.Kind.RUN_BUFF and Profile.take_supply(supply.id, 1) > 0:
			active_supplies.append(supply.id)
	bandages = Profile.take_supply(SupplyCatalog.BANDAGE, bandage_limit)
	carried_changed.emit()


## Soma cinzas recolhidas (aceita frações; só o inteiro aparece).
func add_ashes(amount: float) -> void:
	_ash_fraction += amount
	var whole := floori(_ash_fraction)
	if whole > 0:
		_ash_fraction -= whole
		carried_ashes += whole
		carried_changed.emit()


## Gasta uma atadura. Retorna [code]false[/code] se não houver.
func use_bandage() -> bool:
	if bandages <= 0:
		return false
	bandages -= 1
	carried_changed.emit()
	return true


func has_supply(supply_id: StringName) -> bool:
	return supply_id in active_supplies


## Fecha a incursão. [param survived]: voltou pela Brecha (guarda tudo) ou
## morreu (perde as cinzas e as ataduras; a vela votiva salva uma parte).
func finish(wave: int, kills: int, survived: bool) -> void:
	if not in_run:
		return
	in_run = false
	runs += 1
	last_wave = wave
	last_kills = kills
	last_survived = survived
	if survived:
		last_ashes_kept = carried_ashes
		Profile.return_supply(SupplyCatalog.BANDAGE, bandages)
	elif has_supply(SupplyCatalog.VOTIVE_CANDLE):
		last_ashes_kept = floori(carried_ashes * SupplyCatalog.CANDLE_KEEP)
	else:
		last_ashes_kept = 0
	last_ashes_lost = carried_ashes - last_ashes_kept
	last_bandages_lost = 0 if survived else bandages
	last_supplies_lost = [] if survived else active_supplies.duplicate()
	Profile.add_ashes(last_ashes_kept)
	Profile.report_run(wave, kills)
	carried_ashes = 0
	bandages = 0
	active_supplies.clear()
	run_finished.emit()
	carried_changed.emit()


## A incursão como o servidor a tem (cinzas carregadas, ataduras): vale a dele.
func apply_server(run: Dictionary) -> void:
	if not in_run or not bool(run.get("in_run", false)):
		return
	carried_ashes = int(run.get("carried", carried_ashes))
	bandages = int(run.get("bandages", bandages))
	if run.get("supplies") is Array:
		active_supplies.clear()
		for id: Variant in run["supplies"]:
			active_supplies.append(StringName(str(id)))
	carried_changed.emit()


func has_runs() -> bool:
	return runs > 0
