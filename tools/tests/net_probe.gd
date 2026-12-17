extends Node
## Sonda de teste da rede: de segundo em segundo imprime o estado do
## cliente (conexão, correções, quem mais está na sala). Entra na cena só
## quando o jogo é aberto com [code]-- --net-probe=SEGUNDOS[/code].

var _left: float = 0.0
var _next: float = 2.0
var _elapsed: float = 0.0
## Pasta onde guardar uma captura da tela a cada relato ("" = não guarda).
var shots: String = ""
## Pedidos à conta (JSON, separados por ";"), mandados um por relato.
var asks: PackedStringArray = []
## Derruba a conexão de propósito neste instante (s); 0 = não derruba.
var drop_at: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_left = 12.0


func setup(seconds: float) -> void:
	_left = seconds


var _last_state: StringName = &""
var _last_anim: StringName = &""


func _process(delta: float) -> void:
	_elapsed += delta
	# Troca de estado do herói e de animação do chefe, na hora (os relatos são de 2 em 2 s).
	var me := get_tree().get_first_node_in_group(&"hero") as Node
	if me != null:
		var now: StringName = me.get(&"state_machine").get_current_state_name()
		if now != _last_state:
			_last_state = now
			print("  t=%.2f heroi->%s vida=%d" % [_elapsed, now, me.get(&"health").current_health])
		var boss: Node2D = Net.get(&"_enemies").strongest()
		if boss != null and boss.get(&"animation_now") != _last_anim:
			_last_anim = boss.get(&"animation_now")
			if String(_last_anim) in ["rage", "hoist", "hoist_hold", "yank", "spit_mid", "stagger"]:
				print("  t=%.2f chefe->%s" % [_elapsed, _last_anim])
	if drop_at > 0.0 and _elapsed >= drop_at:
		drop_at = 0.0
		print("SONDA derrubando a conexao")
		Net.drop_connection()
	if _elapsed >= _next:
		_next += 2.0
		var hero := get_tree().get_first_node_in_group(&"hero") as Node2D
		print("SONDA t=%.0f status=%d id=%d sala=%s correcoes=%d outros=%d inimigos=%d heroi=%s vida=%s mana=%s abates=%d cinzas=%s guardadas=%d nivel=%d xp=%d ataduras=%d regiao=[%s] evento=[%s] missao=[%s sala=%d %d/%d aberta=%s porta=%d/%d pira=%d] fogueira=%d grupo=%s chefe=[%s]" % [
			_elapsed, Net.status, Net.my_id, WorldState.room_id, Net.corrections, Net.others_in_room(),
			Net.enemies_in_room(), hero.global_position.round() if hero else Vector2.ZERO,
			hero.get(&"health").current_health if hero else 0, roundi(hero.get(&"mana").current) if hero else 0,
			WorldState.kills, RunRecord.carried_ashes, Profile.ashes, HeroProgress.level(Profile.selected_hero),
			HeroProgress.xp(Profile.selected_hero), RunRecord.bandages, WorldState.plague_line(), WorldState.event_line(), WorldState.mission_id, WorldState.mission_stage, WorldState.mission_progress, WorldState.mission_total, WorldState.mission_open, WorldState.mission_at_gate, WorldState.mission_group, WorldState.mission_ward, WorldState.raid_board.size(), WorldState.my_party().get("nicks", []), WorldState.global_boss_line(),
		])
		if not asks.is_empty():
			var ask: Variant = JSON.parse_string(asks[0])
			asks.remove_at(0)
			if ask is Dictionary:
				if ask.has("map"):
					# Teste do gesto do mapa: abre ou fecha o mapa da região.
					MapLayer.call(&"open" if ask["map"] else &"close")
				elif ask.has("warp"):
					# Teste: pula para uma sala do mundo (o servidor da máquina
					# aceita depois de um debug_warp).
					WorldState.room_id = StringName(str(ask["warp"]))
					WorldState.arrival_exit = &""
					SceneFlow.go_to_room()
				elif ask.has("call"):
					# Teste: chama uma função do Net (ex.: {"call":"warp","args":["cemetery"]}).
					Net.callv(StringName(str(ask["call"])), ask.get("args", []))
				elif ask.has("pause"):
					# Teste de tela: abre o menu do Esc (pausa).
					get_tree().paused = true
					PauseLayer.get_node("ControlsMenu").call(&"open")
				elif ask.has("home"):
					# Teste: a linha "Voltar ao Refúgio" do menu do Esc.
					PauseLayer.get_node("ControlsMenu").call(&"close")
					Net.return_home()
				elif ask.has("open"):
					# Teste de tela: abre o menu com este nome na cena.
					var menu := get_tree().current_scene.find_child(str(ask["open"]), true, false)
					if menu != null and ask.has("tab"):
						menu.call(&"open_tab", StringName(str(ask["tab"])))
					elif menu != null:
						menu.call(&"open")
				else:
					Net.request(ask)
		if hero != null:
			print("  heroi: estado=%s olhando_o_mapa=%s mapa_aberto=%s" % [
				hero.get(&"state_machine").get_current_state_name(), hero.call(&"is_emoting", &"map"), MapLayer.is_open()])
		if shots != "":
			get_viewport().get_texture().get_image().save_png("%s/t%02d.png" % [shots, int(_elapsed)])
		var near: Node2D = Net.get(&"_enemies").nearest(hero.global_position) if hero else null
		if near != null:
			print("  perto: %s em %s vida=%d aviso=%.2f anim=%s" % [near.name, near.global_position.round(), near.get(&"health").current_health, near.get(&"windup_progress"), near.get(&"animation_now")])
	if _elapsed >= _left:
		get_tree().quit()
