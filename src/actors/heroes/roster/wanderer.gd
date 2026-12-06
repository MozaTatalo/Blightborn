class_name WandererHero
extends RefCounted
## Aurélio, o Andarilho: quem é e os nós da árvore dele. A arma e os golpes ficam na classe
## dele (roster/classes/general.gd): General, a única.
## Lore em docs/02_Herois/O Andarilho.md.


static func build() -> HeroData:
	var hero := HeroData.new()
	hero.id = &"wanderer"
	hero.display_name = "Aurélio"
	hero.epithet = "enterrou a própria vila e seguiu andando"
	hero.glow_color = Color(1.0, 0.58, 0.18)
	hero.classes = [GeneralClass.build()]
	# Gestos das teclas 1 a 5. A quinta fica vaga: é a da história dele, ainda por escrever.
	hero.emotes = [
		EmoteData.make(&"low_guard", "Guarda baixa", &"emote_guard_in", 0.67, &"emote_guard"),
		EmoteData.make(&"rest", "Sentar e descansar", &"emote_sit_in", 0.8, &"emote_sit"),
		EmoteData.make(&"map", "Olhar o mapa", &"emote_map_in", 1.1, &"emote_map"),
		EmoteData.make(&"inspect", "Inspecionar a arma", &"emote_inspect", 2.33),
		null,
	]
	hero.talents = _skill_tab() + _combo_tab() + _attribute_tab()
	return hero


## Aba Habilidades: além dos nós das quatro habilidades (que vêm da classe),
## a Brasa, que mexe em mana, dano e recarga delas.
static func _skill_tab() -> Array[TalentData]:
	return [
		TalentData.make(&"kept_ember", "Brasa", "Brasa Guardada", "+%s%% de mana ganha", &"mana_gain", 0.10, 3, 3),
		TalentData.make(&"steady_hand", "Brasa", "Mão Firme", "+%s%% de dano nas habilidades", &"skill_mult", 0.06, 5, 5),
		TalentData.make(&"short_rest", "Brasa", "Recarga Curta", "Habilidades recarregam %s%% mais rápido", &"cooldown_discount", 0.06, 3, 9, &"kept_ember"),
		TalentData.make(&"first_ember", "Brasa", "Primeira Brasa", "Começa a incursão com mais um quarto de mana", &"start_mana", 1.0, 1, 14),
	]


## Aba Combos: os golpes direcionais (o primeiro grau libera, os outros dão
## dano naquele golpe) e a técnica do combo do Z.
static func _combo_tab() -> Array[TalentData]:
	var tab := TalentData.TAB_COMBOS
	var nodes: Array[TalentData] = [
		_directional(&"dir_side", ClassData.SIDE, "Corte de Lado", "Dois toques para um lado no meio do combo: corta para lá e o combo segue.", [2, 12, 24]),
		_directional(&"dir_up", ClassData.UP, "Corte que Sobe", "Dois toques para cima: sobe com a lâmina e leva o inimigo junto.", [5, 16, 28]),
		_directional(&"dir_down", ClassData.DOWN, "Cravar a Lâmina", "Dois toques para baixo: crava a espada e derruba quem está em volta. No ar, mergulha.", [8, 20, 32]),
		TalentData.make(&"quick_hands", "Técnica", "Mãos Rápidas", "Golpes do combo %s%% mais rápidos", &"attack_speed", 0.05, 3, 4).on_tab(tab),
		TalentData.make(&"long_charge", "Técnica", "Investida Longa", "+%s%% de dano no golpe correndo", &"dash_mult", 0.25, 2, 6).on_tab(tab),
		TalentData.make(&"falling_blade", "Técnica", "Queda de Lâmina", "+%s%% de dano no golpe no ar", &"air_mult", 0.25, 2, 10).on_tab(tab),
		TalentData.make(&"finisher", "Técnica", "Golpe de Misericórdia", "+%s%% de dano nos golpes pesados (3º e 4º Z, cravar)", &"heavy_mult", 0.15, 3, 12).on_tab(tab),
	]
	return nodes


static func _directional(node_id: StringName, key: StringName, title: String, description: String, levels: Array[int]) -> TalentData:
	var node := TalentData.stepped(node_id, TalentData.TAB_COMBOS, "Golpes direcionais", title, description,
		HeroStats.DIRECTIONAL_STATS[key], 1.0, levels, [1, 1, 2])
	node.directional = key
	return node


## Aba Atributos: os números de base (dez graus cada, cada vez mais caros
## em nível) e a Estrada, de movimento e sobrevivência.
static func _attribute_tab() -> Array[TalentData]:
	var tab := TalentData.TAB_ATTRIBUTES
	var steps: Array[int] = [2, 4, 6, 9, 12, 16, 20, 25, 30, 36]
	return [
		TalentData.stepped(&"hide", tab, "Atributos", "Vida", "+%s de vida máxima", &"max_health", 10.0, steps),
		TalentData.stepped(&"edge", tab, "Atributos", "Ataque", "+%s%% de dano em todos os golpes e habilidades", &"damage_mult", 0.04, steps),
		TalentData.stepped(&"guard", tab, "Atributos", "Defesa", "-%s%% de dano recebido", &"defense", 0.03, steps),
		TalentData.make(&"sidestep", "Estrada", "Passo de Lado", "A esquiva recarrega %s%% mais rápido", &"dodge_haste", 0.12, 3, 2).on_tab(tab),
		TalentData.make(&"long_step", "Estrada", "Passo Largo", "A esquiva vai %s%% mais longe", &"dodge_reach", 0.10, 2, 4).on_tab(tab),
		TalentData.make(&"stubborn", "Estrada", "Teimosia", "+%s s sem levar dano depois de apanhar", &"mercy", 0.2, 2, 6).on_tab(tab),
		TalentData.make(&"double_jump", "Estrada", "Pulo Duplo", "Um segundo pulo no ar", &"double_jump", 1.0, 1, 8, &"", 2).on_tab(tab),
		TalentData.make(&"blood_price", "Estrada", "Preço de Sangue", "Recupera %s de vida a cada abate", &"heal_on_kill", 2.0, 2, 10, &"hide").on_tab(tab),
		TalentData.make(&"reflex", "Estrada", "Reflexo de Quem Sobrou", "Esquiva perfeita rende +%s de mana", &"perfect_mana", 10.0, 2, 12, &"sidestep").on_tab(tab),
	]
