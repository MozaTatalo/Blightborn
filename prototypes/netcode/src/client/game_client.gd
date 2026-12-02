class_name GameClient
extends Node2D
## Cliente do protótipo.
##
## Manda só os botões ao servidor. O próprio herói é PREVISTO na hora com
## as mesmas regras do servidor e CORRIGIDO quando o retrato oficial chega
## diferente; os outros heróis e os inimigos são desenhados um pouco no
## passado, entre dois retratos, para o movimento ficar liso.
##
## Também é a bancada de teste: atraso e perda de rede falsos, predição e
## compensação ligadas ou desligadas, heróis falsos na sala.

const RTT_OPTIONS: Array[int] = [0, 50, 100, 150, 250]
const LOSS_OPTIONS: Array[float] = [0.0, 0.02, 0.05]
const BOT_OPTIONS: Array[int] = [0, 9, 24, 49]
const VIEW := Vector2(640.0, 360.0)

var my_id: int = 0
## Predição ligada. Desligada, o herói só anda quando o servidor responde.
var predict: bool = true
var compensation: bool = true
var show_ghost: bool = false
## Joga sozinho (teste automático): fica parado e esquiva quando vê o golpe vindo.
var scripted: bool = false
var rtt_index: int = 2
var loss_index: int = 0
var bot_index: int = 2

## Contadores lidos pelo teste automático.
var corrections: int = 0
var worst_correction: float = 0.0
var hits_taken: int = 0
var dodges: int = 0
var enemy_hits: int = 0
var dodge_presses: int = 0

var _api := SceneMultiplayer.new()
var _out := LagLink.new()
var _in := LagLink.new()
var _client_tick: int = 0
var _inputs: Dictionary[int, int] = {}
var _predicted := HeroState.new()
var _official := HeroState.new()
var _server_tick: int = 0
var _ticks_since_snapshot: int = 0
var _snapshots: Array[Dictionary] = []
var _render_tick: float = 0.0
## Diferença entre onde o herói estava na tela e onde a correção o pôs; some aos poucos.
var _visual_offset := Vector2.ZERO
var _floaters: Array[Dictionary] = []
var _stats := {"step_usec": 0, "bytes": 0, "heroes": 0, "rtt": 0}
var _correction_window: Array[int] = []
var _font: Font


func start(host: String, port: int) -> Error:
	_font = ThemeDB.fallback_font
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(host, port)
	if error != OK:
		return error
	_api.root_path = get_path()
	_api.multiplayer_peer = peer
	_api.peer_packet.connect(_on_packet)
	_apply_link()
	return OK


func _apply_link() -> void:
	for link: LagLink in [_out, _in]:
		link.rtt_ms = RTT_OPTIONS[rtt_index]
		link.loss = LOSS_OPTIONS[loss_index]


func _physics_process(_delta: float) -> void:
	if _api.multiplayer_peer == null:
		return
	_api.poll()
	for item: Dictionary in _in.pop_due():
		_handle(item["packet"])
	if my_id != 0:
		_step()
	for item: Dictionary in _out.pop_due():
		var mode := MultiplayerPeer.TRANSFER_MODE_RELIABLE if item["reliable"] else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
		_api.send_bytes(item["packet"], 1, mode, 0)
	queue_redraw()


func _step() -> void:
	var buttons := _script_buttons() if scripted else _keyboard_buttons()
	_client_tick += 1
	_inputs[_client_tick] = buttons
	_inputs.erase(_client_tick - 240)
	if predict:
		HeroSim.step(_predicted, buttons)
	else:
		_predicted = _official.copy()
	_send_input()

	_ticks_since_snapshot += 1
	var target := float(_server_tick + _ticks_since_snapshot - Protocol.INTERP_TICKS)
	if absf(target - _render_tick) > 10.0:
		_render_tick = target
	else:
		_render_tick += 1.0 + (target - _render_tick) * 0.05
	_visual_offset *= 0.8
	for floater: Dictionary in _floaters:
		floater["life"] = int(floater["life"]) - 1
		floater["pos"] = (floater["pos"] as Vector2) + Vector2(0.0, -0.4)
	_floaters = _floaters.filter(func(floater: Dictionary) -> bool: return int(floater["life"]) > 0)
	while not _correction_window.is_empty() and _correction_window[0] < _client_tick - 300:
		_correction_window.pop_front()


# --- Entrada -----------------------------------------------------------------------

func _keyboard_buttons() -> int:
	var buttons := 0
	if Input.is_physical_key_pressed(KEY_LEFT):
		buttons |= HeroSim.LEFT
	if Input.is_physical_key_pressed(KEY_RIGHT):
		buttons |= HeroSim.RIGHT
	if Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_SPACE):
		buttons |= HeroSim.JUMP
	if Input.is_physical_key_pressed(KEY_Z):
		buttons |= HeroSim.ATTACK
	if Input.is_physical_key_pressed(KEY_X):
		buttons |= HeroSim.DODGE
	return buttons


## Jogador de teste: fica perto de x = 300 e esquiva 3 passos antes de o
## golpe aparecer na tela dele. Reage ao que VÊ, como uma pessoa.
func _script_buttons() -> int:
	var me := _predicted
	for enemy: Dictionary in _view(&"enemies").values():
		var pos: Vector2 = enemy["pos"]
		var about_to_hit := int(enemy["state"]) == EnemyState.WINDUP and int(enemy["timer"]) >= EnemyState.WINDUP_TICKS - 3
		if about_to_hit and absf(pos.x - me.pos.x) < 60.0 and absf(pos.y - me.pos.y) < 30.0:
			if me.state == HeroState.FREE and me.dodge_cd == 0 and me.prev_buttons & HeroSim.DODGE == 0:
				dodge_presses += 1
				return HeroSim.DODGE
	if me.pos.x < 285.0:
		return HeroSim.RIGHT
	if me.pos.x > 315.0:
		return HeroSim.LEFT
	return 0


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_F1:
			rtt_index = maxi(rtt_index - 1, 0)
		KEY_F2:
			rtt_index = mini(rtt_index + 1, RTT_OPTIONS.size() - 1)
		KEY_F3:
			predict = not predict
			_predicted = _official.copy()
		KEY_F4:
			compensation = not compensation
		KEY_F5:
			bot_index = (bot_index + 1) % BOT_OPTIONS.size()
		KEY_F6:
			loss_index = (loss_index + 1) % LOSS_OPTIONS.size()
		KEY_F7:
			show_ghost = not show_ghost
		_:
			return
	_apply_link()
	send_config()


# --- Envio -------------------------------------------------------------------------

func _send_input() -> void:
	var count := mini(Protocol.INPUT_REDUNDANCY, _client_tick)
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(Protocol.INPUT)
	buffer.put_u32(_server_tick + _ticks_since_snapshot)
	buffer.put_u32(_client_tick)
	buffer.put_u8(count)
	for index: int in count:
		buffer.put_u8(_inputs.get(_client_tick - (count - 1 - index), 0))
	_out.push(buffer.data_array, false)


func send_config() -> void:
	var buffer := StreamPeerBuffer.new()
	buffer.put_u8(Protocol.CONFIG)
	buffer.put_u8(BOT_OPTIONS[bot_index])
	buffer.put_u8(1 if compensation else 0)
	_out.push(buffer.data_array, true)


# --- Recebimento -------------------------------------------------------------------

func _on_packet(_peer: int, packet: PackedByteArray) -> void:
	if packet.is_empty():
		return
	_in.push(packet, packet[0] != Protocol.SNAPSHOT)


func _handle(packet: PackedByteArray) -> void:
	var buffer := StreamPeerBuffer.new()
	buffer.data_array = packet
	match buffer.get_u8():
		Protocol.WELCOME:
			my_id = buffer.get_u16()
			send_config()
		Protocol.SNAPSHOT:
			_read_snapshot(buffer)
		Protocol.EVENT:
			_read_event(buffer)
		Protocol.STATS:
			_stats["step_usec"] = buffer.get_u32()
			_stats["bytes"] = buffer.get_u32()
			_stats["heroes"] = buffer.get_u8()
			_stats["rtt"] = buffer.get_u8()


func _read_snapshot(buffer: StreamPeerBuffer) -> void:
	var tick := buffer.get_u32()
	var ack := buffer.get_u32()
	if tick <= _server_tick:
		return
	_server_tick = tick
	_ticks_since_snapshot = 0
	_official = HeroState.read(buffer)

	var heroes := {}
	for index: int in buffer.get_u8():
		var id := buffer.get_u16()
		heroes[id] = _read_entity(buffer)
	var enemies := {}
	for index: int in buffer.get_u8():
		var id := buffer.get_u8()
		enemies[id] = _read_entity(buffer)
	_snapshots.append({"tick": tick, "heroes": heroes, "enemies": enemies})
	if _snapshots.size() > 40:
		_snapshots.pop_front()
	if predict:
		_reconcile(ack)


func _read_entity(buffer: StreamPeerBuffer) -> Dictionary:
	var x := buffer.get_16() / Protocol.POSITION_SCALE
	var y := buffer.get_16() / Protocol.POSITION_SCALE
	var flags := buffer.get_u8()
	return {
		"pos": Vector2(x, y), "state": flags & 7, "facing": 1 if flags & 8 else -1,
		"hp": buffer.get_u8(), "timer": buffer.get_u8(),
	}


## Correção: parte do estado oficial e refaz as entradas que o servidor
## ainda não tinha usado. Se der no mesmo lugar em que o herói já estava na
## tela, ninguém nota nada.
func _reconcile(ack: int) -> void:
	var before := _predicted.pos
	var state := _official.copy()
	for tick: int in range(ack + 1, _client_tick + 1):
		if _inputs.has(tick):
			HeroSim.step(state, _inputs[tick])
	_predicted = state
	var error := before - state.pos
	if error.length() > 0.5:
		corrections += 1
		worst_correction = maxf(worst_correction, error.length())
		_correction_window.append(_client_tick)
		# Erro pequeno é desfeito aos poucos na tela; erro grande pula de vez.
		if error.length() < 48.0:
			_visual_offset += error


func _read_event(buffer: StreamPeerBuffer) -> void:
	var kind := buffer.get_u8()
	var subject := buffer.get_u16()
	var value := buffer.get_u8()
	match kind:
		Protocol.EVENT_ENEMY_DAMAGED:
			enemy_hits += 1
			var enemy: Dictionary = _view(&"enemies").get(subject, {})
			if not enemy.is_empty():
				_float_text("-%d" % value, (enemy["pos"] as Vector2) + Vector2(0.0, -34.0), Color(1.0, 0.9, 0.6))
		Protocol.EVENT_HURT:
			hits_taken += 1
			_float_text("-%d" % value, _predicted.pos + Vector2(0.0, -36.0), Color(1.0, 0.3, 0.25))
		Protocol.EVENT_DODGED:
			dodges += 1
			_float_text("ESQUIVOU!", _predicted.pos + Vector2(-20.0, -40.0), Color(0.6, 1.0, 0.7))


func _float_text(text: String, at: Vector2, color: Color) -> void:
	_floaters.append({"text": text, "pos": at, "color": color, "life": 50})


# --- Vista interpolada ---------------------------------------------------------------

## Heróis ou inimigos como devem aparecer agora: entre os dois retratos que
## cercam o instante desenhado.
func _view(kind: StringName) -> Dictionary:
	if _snapshots.is_empty():
		return {}
	var older: Dictionary = _snapshots[0]
	var newer: Dictionary = _snapshots[_snapshots.size() - 1]
	for index: int in range(_snapshots.size() - 1, -1, -1):
		if float(_snapshots[index]["tick"]) <= _render_tick:
			older = _snapshots[index]
			newer = _snapshots[mini(index + 1, _snapshots.size() - 1)]
			break
	var span := float(newer["tick"]) - float(older["tick"])
	var weight := 0.0 if span <= 0.0 else clampf((_render_tick - float(older["tick"])) / span, 0.0, 1.0)
	var result := {}
	var later: Dictionary = newer[kind]
	for id: int in older[kind]:
		var entity: Dictionary = (older[kind][id] as Dictionary).duplicate()
		if later.has(id):
			var other: Dictionary = later[id]
			entity["pos"] = (entity["pos"] as Vector2).lerp(other["pos"], weight)
			# Dentro do mesmo estado o relógio anda junto com o desenho.
			if int(other["state"]) == int(entity["state"]):
				entity["timer"] = roundi(lerpf(float(entity["timer"]), float(other["timer"]), weight))
		result[id] = entity
	return result


# --- Desenho -----------------------------------------------------------------------

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.07, 0.07, 0.09))
	if my_id == 0:
		draw_string(_font, Vector2(240.0, 180.0), "Conectando ao servidor...", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10)
		return
	var me := _predicted
	var camera := clampf(me.pos.x - VIEW.x * 0.5, 0.0, Level.WIDTH - VIEW.x)
	draw_set_transform(Vector2(-camera, 0.0))
	draw_rect(Rect2(0.0, Level.FLOOR, Level.WIDTH, VIEW.y - Level.FLOOR), Color(0.16, 0.14, 0.13))
	for platform: Vector3 in Level.PLATFORMS:
		draw_rect(Rect2(platform.x, platform.z, platform.y - platform.x, 5.0), Color(0.3, 0.26, 0.22))

	for enemy: Dictionary in _view(&"enemies").values():
		_draw_enemy(enemy)
	var heroes := _view(&"heroes")
	for id: int in heroes:
		if id != my_id:
			_draw_hero(heroes[id]["pos"], heroes[id]["state"], heroes[id]["timer"], heroes[id]["facing"], Color(0.4, 0.5, 0.68, 0.75))
	if show_ghost:
		draw_rect(Rect2(_official.pos + Vector2(-6.0, -28.0), Vector2(12.0, 28.0)), Color(1.0, 0.3, 0.3), false, 1.0)
	_draw_hero(me.pos + _visual_offset, me.state, me.timer, me.facing, Color(0.96, 0.86, 0.55))
	for floater: Dictionary in _floaters:
		var color: Color = floater["color"]
		color.a = clampf(int(floater["life"]) / 20.0, 0.0, 1.0)
		draw_string(_font, floater["pos"], floater["text"], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, color)
	draw_set_transform(Vector2.ZERO)
	_draw_hud()


func _draw_hero(at: Vector2, state: int, timer: int, facing: int, color: Color) -> void:
	if state == HeroState.DEAD:
		draw_rect(Rect2(at + Vector2(-14.0, -6.0), Vector2(28.0, 6.0)), Color(0.35, 0.35, 0.35, color.a))
		return
	if state == HeroState.DODGE:
		color.a *= 0.4
	elif state == HeroState.HURT:
		color = Color(1.0, 0.4, 0.35, color.a)
	draw_rect(Rect2(at + Vector2(-6.0, -28.0), Vector2(12.0, 28.0)), color)
	draw_rect(Rect2(at + Vector2(2.0 if facing > 0 else -5.0, -24.0), Vector2(3.0, 3.0)), Color(0.1, 0.1, 0.1, color.a))
	if state == HeroState.ATTACK and timer >= HeroSim.ATTACK_ACTIVE_FROM and timer < HeroSim.ATTACK_ACTIVE_TO:
		var reach := HeroSim.ATTACK_REACH * facing
		draw_rect(Rect2(at + Vector2(minf(0.0, reach), -22.0), Vector2(absf(reach), 6.0)), Color(1.0, 1.0, 0.9, color.a))


func _draw_enemy(enemy: Dictionary) -> void:
	var at: Vector2 = enemy["pos"]
	var state: int = enemy["state"]
	var facing: int = enemy["facing"]
	if state == EnemyState.DEAD:
		return
	var color := Color(0.42, 0.48, 0.24)
	match state:
		EnemyState.WINDUP:
			# O aviso: o inimigo vai acendendo até o golpe sair.
			color = color.lerp(Color(1.0, 0.6, 0.1), clampf(int(enemy["timer"]) / float(EnemyState.WINDUP_TICKS), 0.0, 1.0))
			draw_string(_font, at + Vector2(-2.0, -32.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, Color(1.0, 0.8, 0.2))
		EnemyState.ACTIVE:
			color = Color(1.0, 0.2, 0.15)
			var reach := EnemyState.REACH * facing
			draw_rect(Rect2(at + Vector2(minf(0.0, reach), -18.0), Vector2(absf(reach), 8.0)), Color(1.0, 0.3, 0.2, 0.8))
		EnemyState.RECOVER:
			color = Color(0.3, 0.33, 0.2)
		EnemyState.STAGGER:
			color = Color(0.85, 0.85, 0.8)
	draw_rect(Rect2(at + Vector2(-8.0, -26.0), Vector2(16.0, 26.0)), color)
	draw_rect(Rect2(at + Vector2(3.0 if facing > 0 else -6.0, -22.0), Vector2(3.0, 3.0)), Color(0.9, 0.2, 0.1))
	var hp := int(enemy["hp"])
	if hp < EnemyState.MAX_HP:
		draw_rect(Rect2(at + Vector2(-8.0, -30.0), Vector2(16.0 * hp / EnemyState.MAX_HP, 2.0)), Color(0.8, 0.2, 0.2))


func _draw_hud() -> void:
	var heroes := int(_stats["heroes"])
	var per_client := float(_stats["bytes"]) / 1024.0
	var lines: Array[String] = [
		"Atraso falso (ida e volta): %d ms  [F1 menos, F2 mais]     Perda de pacotes: %d%%  [F6]" % [RTT_OPTIONS[rtt_index], roundi(LOSS_OPTIONS[loss_index] * 100.0)],
		"Predição: %s  [F3]     Compensação da esquiva: %s  [F4]     Heróis falsos: %d  [F5]" % [_on_off(predict), _on_off(compensation), BOT_OPTIONS[bot_index]],
		"Servidor: %.2f ms por passo (limite 16,6)   |   envio por jogador: %.1f KB/s   |   sala com %d jogadores de verdade: %.0f KB/s" % [float(_stats["step_usec"]) / 1000.0, per_client, heroes, per_client * heroes],
		"Atraso medido pelo servidor: %d ms   |   correções nos últimos 5 s: %d   |   vida: %d" % [int(_stats["rtt"]), _correction_window.size(), _predicted.hp],
	]
	draw_rect(Rect2(0.0, 0.0, VIEW.x, 46.0), Color(0.0, 0.0, 0.0, 0.6))
	for index: int in lines.size():
		draw_string(_font, Vector2(6.0, 10.0 + index * 10.0), lines[index], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 7, Color(0.85, 0.85, 0.8))
	draw_string(_font, Vector2(6.0, VIEW.y - 6.0), "Setas andam   Seta para cima ou Espaço pula   Z ataca   X esquiva   F7 mostra onde o servidor te vê", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 7, Color(0.6, 0.6, 0.58))


func _on_off(value: bool) -> String:
	return "LIGADA" if value else "DESLIGADA"
