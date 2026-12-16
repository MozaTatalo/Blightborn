class_name WorldKeys
extends RefCounted
## As trancas do mapa aberto: trechos que só se abrem para quem já venceu
## uma raid (decisão do Italo, 2026-12-06). Do Refúgio vê-se os Arredores,
## o Cemitério, os Túneis e o Posto Avançado; vencido o Coveiro, abre-se a
## Passarela da Muralha (e dela a Falha); vencido o Carrasco, as Casas do
## Reino (pela porta leste do Acampamento e pelo poço dos Túneis). Não há
## chave nem item (Italo, 2026-12-11): é a conquista da raid. O motivo de
## cada tranca na história é do Italo; o texto da placa mora em [method hint].
##
## Cada tranca é uma barreira física numa camada própria: o herói de quem
## ainda não venceu a raid colide com ela, o de quem venceu passa direto.
## Por isso cada chave tem um bit de colisão ([method bit]). A conta guarda
## as raids vencidas como missões cumpridas ([AccountState]).

## Chave -> missão (raid) que a dá, bit de colisão da barreira e quem se vence.
const KEYS: Dictionary[StringName, Dictionary] = {
	&"gravedigger": {"mission": &"last_rites", "bit": 128, "boss": "o Coveiro"},
	&"executioner": {"mission": &"tower_trial", "bit": 256, "boss": "o Carrasco"},
}


## A conta [param state] já tem a chave [param key]? Chave sem raid ainda
## (a raid não existe no jogo) fica sempre trancada.
static func has(state: AccountState, key: StringName) -> bool:
	if key == &"" or not KEYS.has(key):
		return true
	var mission: StringName = KEYS[key]["mission"]
	return mission != &"" and state != null and state.mission_count(mission) > 0


## Bit de colisão da barreira da chave [param key].
static func bit(key: StringName) -> int:
	return int(KEYS[key]["bit"]) if KEYS.has(key) else 0


## Os bits das barreiras que ainda prendem quem tem a conta [param state].
static func lock_mask(state: AccountState) -> int:
	var mask := 0
	for key: StringName in KEYS:
		if not has(state, key):
			mask |= bit(key)
	return mask


## Texto da placa de uma passagem trancada.
static func hint(key: StringName) -> String:
	return "trancado: vença %s" % str(KEYS[key]["boss"]) if KEYS.has(key) else ""
