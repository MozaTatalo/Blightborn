class_name Finds
extends RefCounted
## Achados do mapa aberto (pente fino 2026-12-16): coisas largadas fora do
## caminho, para quem explora. Cada pessoa pega cada achado uma vez só, para
## sempre (fica na conta); o servidor é quem dá.
##
## - Bolsa de cinzas: [constant ASHES] cinzas carregadas (perdem-se se morrer
##   antes de voltar ao Refúgio, como as dos abates).
## - Pano de atadura: a cada [constant CLOTH_PER_BANDAGE] panos, sai-se do
##   Refúgio com uma atadura a mais.
##
## Números provisórios, para o Italo ajustar.

const ASH_POUCH := &"ash_pouch"
const CLOTH := &"bandage_cloth"
const ASHES := 25
const CLOTH_PER_BANDAGE := 3
## Distância (px) em que o herói pega o achado só de passar.
const REACH := Vector2(22.0, 40.0)


## Nome do achado, mostrado por cima dele quando o herói chega perto.
static func title(kind: StringName) -> String:
	return "Bolsa de cinzas" if kind == ASH_POUCH else "Pano de atadura"


## A peça do atlas que mostra o achado (o nome do tipo é o da peça).
static func prop_of(kind: StringName) -> StringName:
	return kind


## Texto que sobe de onde estava o achado ao ser pego.
static func pickup_text(kind: StringName, state: AccountState) -> String:
	if kind == ASH_POUCH:
		return "Bolsa de cinzas: +%d" % ASHES
	var cloth := state.cloth_found()
	var step := cloth % CLOTH_PER_BANDAGE
	if step == 0:
		return "Pano de atadura: +1 atadura levada do Refúgio"
	return "Pano de atadura (%d/%d)" % [step, CLOTH_PER_BANDAGE]


## O herói, em [param hero] (coordenadas da sala), alcança o achado em [param at]?
static func reaches(hero: Vector2, at: Vector2) -> bool:
	return absf(hero.x - at.x) <= REACH.x and hero.y <= at.y + 4.0 and hero.y >= at.y - REACH.y
