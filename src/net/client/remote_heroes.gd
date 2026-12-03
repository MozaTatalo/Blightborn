class_name RemoteHeroes
extends Node
## Os heróis dos outros jogadores na sala.
##
## São bonecos: não leem teclado, não colidem, não rodam regra nenhuma. Só
## recebem do servidor onde estão e qual animação tocam, e são desenhados
## um pouco no passado, entre dois retratos, para o movimento ficar liso.

const HERO_SCENE := preload("res://src/actors/heroes/hero.tscn")
const KEPT_SNAPSHOTS := 40

## id do jogador -> { hero: Hero, animation: int, serial: int }
var _puppets: Dictionary[int, Dictionary] = {}
## Retratos recebidos, o mais antigo primeiro: { tick, others }.
var _snapshots: Array[Dictionary] = []
var _parent: Node
var _render_tick: float = 0.0


## Onde os bonecos entram na cena (o mesmo nó que guarda o herói local).
func attach(parent: Node) -> void:
	clear()
	_parent = parent


func clear() -> void:
	for puppet: Dictionary in _puppets.values():
		if is_instance_valid(puppet["hero"]):
			(puppet["hero"] as Node).queue_free()
	_puppets.clear()
	_snapshots.clear()
	_parent = null


func count() -> int:
	return _puppets.size()


## Passo do servidor que está na tela agora (os outros são desenhados no passado).
func render_tick() -> float:
	return _render_tick


## O herói de outro jogador apanhou: sangue e número em cima dele.
func show_hit(id: int, amount: int, side: Vector2) -> void:
	var hero := _hero_of(id)
	if hero == null:
		return
	Vfx.blood(hero.global_position + Vector2(0, -12), side, 8)
	Vfx.damage_number(hero.global_position, amount, Color(0.95, 0.25, 0.2))


## Outro jogador soltou um acerto próprio (projétil, área): só o efeito.
func show_strike(id: int, index: int, facing_right: bool) -> void:
	var hero := _hero_of(id)
	if hero == null:
		return
	var strikes := NetProtocol.strikes_of(hero.hero_class)
	if index >= strikes.size():
		return
	StrikeArea.spawn(hero, strikes[index], Vector2.RIGHT if facing_right else Vector2.LEFT, 0, 0.0,
		hero.hero_class.trail_color, true)


## Onde o herói do jogador [param id] está na tela ([constant Vector2.INF] = não está).
func position_of(id: int) -> Vector2:
	var hero := _hero_of(id)
	return hero.global_position if hero != null else Vector2.INF


func nick_of(id: int) -> String:
	return str(_puppets[id]["nick"]) if _puppets.has(id) else ""


func _hero_of(id: int) -> Hero:
	if not _puppets.has(id):
		return null
	var hero: Hero = _puppets[id]["hero"]
	return hero if is_instance_valid(hero) and hero.visible else null


## Chegou alguém (ou alguém trocou de herói ou classe): monta o boneco.
func add(info: Dictionary) -> void:
	if not is_instance_valid(_parent):
		return
	var id := int(info.get("id", 0))
	remove(id)
	var hero := HERO_SCENE.instantiate() as Hero
	hero.loadout = HeroLoadout.from_dict(info)
	hero.local_control = false
	hero.collision_layer = 0
	hero.collision_mask = 0
	hero.visible = false  # aparece quando chegar a primeira posição
	_parent.add_child(hero)
	hero.remove_from_group(&"hero")
	hero.hurtbox.set_deferred("monitorable", false)
	hero.add_child(_name_tag(str(info.get("nick", ""))))
	_puppets[id] = {"hero": hero, "animation": -1, "serial": -1, "nick": str(info.get("nick", ""))}


func remove(id: int) -> void:
	if not _puppets.has(id):
		return
	var hero: Node = _puppets[id]["hero"]
	if is_instance_valid(hero):
		hero.queue_free()
	_puppets.erase(id)


## Guarda um retrato do servidor. [param others]: id -> { pos, animation, serial, flags }.
func push(tick: int, others: Dictionary) -> void:
	_snapshots.append({"tick": tick, "others": others})
	if _snapshots.size() > KEPT_SNAPSHOTS:
		_snapshots.pop_front()


## Desenha todo mundo como estava no passo [param target] do servidor.
func render(target: float, delta: float) -> void:
	# O relógio do desenho persegue o alvo sem dar tranco.
	if absf(target - _render_tick) > 10.0:
		_render_tick = target
	else:
		_render_tick += delta * NetProtocol.TICK_RATE + (target - _render_tick) * 0.05
	if _snapshots.is_empty():
		return
	var older: Dictionary = _snapshots[0]
	var newer: Dictionary = _snapshots[_snapshots.size() - 1]
	for index: int in range(_snapshots.size() - 1, -1, -1):
		if float(_snapshots[index]["tick"]) <= _render_tick:
			older = _snapshots[index]
			newer = _snapshots[mini(index + 1, _snapshots.size() - 1)]
			break
	var span := float(newer["tick"]) - float(older["tick"])
	var weight := 0.0 if span <= 0.0 else clampf((_render_tick - float(older["tick"])) / span, 0.0, 1.0)
	for id: int in _puppets:
		var puppet: Dictionary = _puppets[id]
		var hero: Hero = puppet["hero"]
		if not is_instance_valid(hero) or not hero.is_node_ready() or not older["others"].has(id):
			continue
		var from: Dictionary = older["others"][id]
		var to: Dictionary = newer["others"].get(id, from)
		hero.global_position = (from["pos"] as Vector2).lerp(to["pos"], weight)
		hero.visible = true
		hero.set_facing(Vector2.RIGHT if int(from["flags"]) & 1 else Vector2.LEFT)
		hero.remote_ablaze = int(from["flags"]) & 4 != 0
		if int(from["animation"]) != int(puppet["animation"]) or int(from["serial"]) != int(puppet["serial"]):
			puppet["animation"] = from["animation"]
			puppet["serial"] = from["serial"]
			var names := NetProtocol.animations()
			hero.play_animation(names[clampi(int(from["animation"]), 0, names.size() - 1)])


func _name_tag(nick: String) -> Label:
	var tag := Label.new()
	tag.text = nick
	tag.add_theme_font_size_override("font_size", 8)
	tag.modulate = Color(0.85, 0.85, 0.8, 0.8)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.position = Vector2(-40.0, -66.0)
	tag.custom_minimum_size = Vector2(80.0, 0.0)
	return tag
