extends Node
## Autoload [code]RunRecord[/code]: memória das incursões desta sessão.
##
## A arena avisa como a incursão terminou; o Refúgio mostra. Só guarda números
## (nada de nós), então sobrevive à troca de cena. Ainda não grava em disco.

signal run_reported

## Quantas vezes o herói atravessou a Brecha e caiu.
var runs: int = 0
var last_wave: int = 0
var last_kills: int = 0
var best_wave: int = 0
var best_kills: int = 0


## Registra o fim de uma incursão.
func report(wave: int, kills: int) -> void:
	runs += 1
	last_wave = wave
	last_kills = kills
	if wave > best_wave or (wave == best_wave and kills > best_kills):
		best_wave = wave
		best_kills = kills
	run_reported.emit()


func has_runs() -> bool:
	return runs > 0
