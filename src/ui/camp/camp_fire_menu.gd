class_name CampFireMenu
extends ListMenu
## A fogueira do acampamento (decisão do Italo, 2026-12-09): obra coletiva
## no meio do mapa. Apagada, só aceita lenha (cinzas guardadas, um punhado
## por vez). Acesa, quem senta descansa (cura a vida), pega ataduras do
## PRÓPRIO estoque até o limite de carga e troca de herói, de arma e de
## árvore; o equipamento troca pelo inventário, como no Refúgio.
##
## Com ela acesa, quem chega guarda as cinzas que carrega, como no
## Refúgio. Não é ponto de renascer. Quem decide tudo é o
## servidor ([code]NetServer._camp_request[/code]); aqui só se mostra e pede.

## Cinzas doadas a cada confirmação.
const HANDFUL := 10

## Menus que a fogueira abre (a sala os cria junto).
var hero_menu: ListMenu
var tree_menu: ListMenu


func _ready() -> void:
	super()
	WorldState.works_changed.connect(_on_changed)
	Profile.changed.connect(_on_changed)
	RunRecord.carried_changed.connect(_on_changed)


func _build() -> void:
	var entry := _work()
	var percent := int(entry.get("percent", 0))
	var state := int(entry.get("state", ServerWorks.State.BUILDING))
	title = "FOGUEIRA DO ACAMPAMENTO"
	if not Net.is_online() or entry.is_empty():
		subtitle = "sem notícia da fogueira (o servidor não respondeu)"
		add_row("none", "Sem conexão", "a fogueira é de todos: só existe com o jogo ligado ao servidor", "", true)
		return
	var can_give := Profile.ashes > 0
	match state:
		ServerWorks.State.BUILDING:
			subtitle = "apagada   ·   lenha: %d%%   ·   todos juntam; acende com 100%%" % percent
			add_row("give", "Juntar lenha", "doa %d cinzas guardadas (você tem %d guardadas)" % [HANDFUL, Profile.ashes],
				"doar %d" % HANDFUL, not can_give)
			add_header("ACESA, AQUI VOCÊ PODERÁ")
			add_row("none", "Guardar as cinzas, descansar, pegar ataduras e trocar de build", "sem voltar ao Refúgio", "", true)
		ServerWorks.State.DESTROYED:
			var minutes := int(entry.get("minutes", 0))
			@warning_ignore("integer_division")
			subtitle = "o fogo morreu   ·   dá para reacender em %d h %02d" % [minutes / 60, minutes % 60]
			add_row("none", "Cinzas frias", "ninguém manteve a lenha; é preciso esperar para juntar de novo", "", true)
		ServerWorks.State.ACTIVE:
			subtitle = "acesa   ·   lenha: %d%%   ·   suas cinzas estão guardadas (%d)" % [percent, Profile.ashes]
			var hero_node := hero
			var hurt := hero_node != null and hero_node.health.current_health < hero_node.health.max_health
			add_row("rest", "Descansar", "a vida volta inteira", "curar" if hurt else "vida cheia", not hurt)
			var carry := WorldState.bandage_carry()
			var stock := Profile.supply_count(SupplyCatalog.BANDAGE)
			var missing := maxi(carry - RunRecord.bandages, 0)
			var take := mini(missing, stock)
			add_row("bandages", "Pegar ataduras do seu estoque",
				"você carrega %d de %d   ·   no seu estoque: %d" % [RunRecord.bandages, carry, stock],
				"pegar %d" % take if take > 0 else ("carga cheia" if missing == 0 else "estoque vazio"), take <= 0)
			add_row("tree", "Árvore de habilidades", "gastar pontos ou refazer a árvore", "abrir")
			add_row("hero", "Trocar de herói e de arma", "quem segue daqui", "abrir")
			add_row("none", "Equipamento", "abra o inventário (I): junto do fogo dá para trocar", "", true)
			add_header("MANTER O FOGO")
			add_row("give", "Pôr mais lenha", "doa %d cinzas guardadas (você tem %d)" % [HANDFUL, Profile.ashes],
				"inteira" if percent >= 100 else "doar %d" % HANDFUL, percent >= 100 or not can_give)


func _choose(row: Dictionary) -> void:
	match str(row["id"]):
		"give":
			Net.request({"do": "work_give", "id": String(WorkCatalog.FORWARD_FIRE), "amount": HANDFUL})
			Sfx.play(&"ui_buy", -4.0)
		"rest":
			Net.request({"do": "camp_rest"})
			Sfx.play(&"ui_confirm", -6.0)
		"bandages":
			Net.request({"do": "camp_bandages"})
			Sfx.play(&"ui_buy", -4.0)
		"tree":
			await close()
			if tree_menu:
				tree_menu.open()
		"hero":
			await close()
			if hero_menu:
				hero_menu.open()


## A obra da fogueira como o servidor a contou ({} = sem notícia).
func _work() -> Dictionary:
	for entry: Variant in WorldState.works:
		if entry is Dictionary and str(entry.get("id", "")) == String(WorkCatalog.FORWARD_FIRE):
			return entry
	return {}


func _on_changed() -> void:
	if visible:
		refresh()
