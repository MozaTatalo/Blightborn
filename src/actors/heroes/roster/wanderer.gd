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
	hero.talents = _skill_tab() + _combo_tab()
	return hero


## Aba Habilidades: além dos nós das quatro habilidades (que vêm da classe),
## as casas da Brasa. A árvore só DESTRAVA (Italo, 2026-12-08): atributos
## sobem por nível e equipamento (ver docs/04_Sistemas/Atributos do Heroi.md).
static func _skill_tab() -> Array[TalentData]:
	var tab := TalentData.TAB_SKILLS
	return [
		# A assinatura (Z segurado) já vem com 1 casa; os 2 graus liberam a 2ª e
		# a 3ª (Italo, 2026-12-08). Com as 3 queimadas, o F desperta.
		TalentData.stepped(&"signature", tab, "Brasa", "Mais Brasa", "+%s casa de brasa para atiçar (Z segurado)", &"signature_slots", 1.0, [6, 14], [1, 2]),
	]


## Aba Golpes: os golpes do meio do combo e o mergulho, que nascem trancados
## e se liberam com um grau só, todos pelo mesmo custo e na ordem que o
## jogador quiser (Italo, 2026-12-07); o Quarto Golpe e o Pulo Duplo.
static func _combo_tab() -> Array[TalentData]:
	var tab := TalentData.TAB_COMBOS
	return [
		TalentData.make(&"move_side", "Golpes", "Corte de Lado", "No meio do combo, dois toques para um lado: vira e corta para lá", &"unlock_side", 1.0, 1, 3).on_tab(tab).unlocks(ClassData.SIDE),
		TalentData.make(&"move_rising", "Golpes", "Corte que Sobe", "No meio do combo, ↑ + Z joga o inimigo para cima", &"unlock_rising", 1.0, 1, 3).on_tab(tab).unlocks(ClassData.UP),
		TalentData.make(&"move_stab", "Golpes", "Cravar a Lâmina", "No meio do combo, ↓ + Z crava a lâmina e fecha o combo", &"unlock_stab", 1.0, 1, 3).on_tab(tab).unlocks(ClassData.DOWN),
		TalentData.make(&"move_dive", "Golpes", "Mergulho", "No ar, ↓ + Z mergulha em diagonal até o chão", &"unlock_dive", 1.0, 1, 3).on_tab(tab).unlocks(ClassData.DOWN_AIR),
		TalentData.make(&"fourth_blow", "Técnica", "Quarto Golpe", "O combo ganha um giro final depois do golpe pesado", &"combo_finisher", 1.0, 1, 8, &"", 2).on_tab(tab),
		TalentData.make(&"double_jump", "Técnica", "Pulo Duplo", "Um segundo pulo no ar", &"double_jump", 1.0, 1, 8, &"", 2).on_tab(tab),
	]
