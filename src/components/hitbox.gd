class_name Hitbox
extends Area2D
## Área ofensiva, ligada só durante a fase ativa de um golpe.
##
## Configure a máscara de colisão para as camadas de [Hurtbox] que ela pode
## atingir (ex.: herói atinge "enemy_hurtbox"). Cada ativação acerta cada alvo
## no máximo uma vez.
##
## O hitbox fica na altura do corpo ([constant SideView.CHEST]): dá para
## escapar de um golpe pulando por cima dele. Um golpe pode trocar essa forma
## pela área que a arma varre no desenho ([method use_box]).

## O golpe valeu (o alvo não estava invulnerável). Quem ataca usa isto para
## hitstop, tremor e som.
signal hit_landed(hurtbox: Hurtbox)

## Distância do centro do dono até o hitbox, na direção do golpe.
@export var reach: float = 14.0

var damage: int = 0
## Empurrão (px/s no chão) aplicado ao alvo.
var knockback: float = 0.0
## Golpe pesado: quebra a postura de quem está no meio de um ataque.
var heavy: bool = false
## Mal deixado no alvo ([code]&"bleed"[/code], [code]&"burn"[/code]) ou vazio.
var affliction: StringName = &""
## Golpe que derruba: quem é atingido cai de costas mesmo estando no chão.
var knockdown: bool = false
## Golpe que lança para cima: velocidade vertical (px/s) dada a quem é
## atingido, que também cai derrubado. 0 = não lança.
var launch: float = 0.0
## Malabarismo: alvo que já está no ar sobe de novo a esta velocidade (px/s).
var juggle: float = 0.0
## O acerto é de um golpe do Z ou do Forte (combo básico): no limite de
## golpes no ar conta como golpe, não como habilidade.
var basic: bool = false
## Deslocamento que o golpe causa no alvo ([Displacement]) ou vazio.
var displace: Displacement
## Quem bate, quando o hitbox não pertence à cena dele (projéteis, áreas de
## habilidade). Vazio = o [member Node.owner].
var attacker: Node
## Crítico de quem bate (herói): chance (acima de 1 = 2º e 3º nível) e bônus
## de dano por nível. Sorteado a cada alvo acertado ([HeroStats.roll_crit]).
var crit_chance: float = 0.0
var crit_bonus: float = 0.0
## Nível do crítico do acerto que está sendo entregue agora (0 = sem crítico).
## Quem apanha lê no [signal Hurtbox.hit_received].
var crit_tier: int = 0
var _already_hit: Array[Hurtbox] = []
## Ligado (vale desde o pedido; [member Area2D.monitoring] só muda no fim do passo).
var _active: bool = false
## Área do golpe atual (relativa aos pés do dono, olhando para a direita);
## vazia = a forma da cena, na altura do corpo.
var _box: Rect2 = Rect2()
var _side: float = 1.0
var _shape_node: CollisionShape2D
var _scene_shape: Shape2D
## Retângulo reaproveitado para as áreas de golpe e a forma já pedida ao nó.
var _box_shape: RectangleShape2D
var _wanted_shape: Shape2D


func _ready() -> void:
	add_to_group(CombatBoxes.GROUP)
	for child: Node in get_children():
		if child is CollisionShape2D:
			_shape_node = child
			_scene_shape = _shape_node.shape
			_wanted_shape = _scene_shape
			break
	monitorable = false
	monitoring = false
	area_entered.connect(_on_area_entered)


## Liga o hitbox com o dano e o empurrão do golpe atual.
func activate(attack_damage: int, attack_knockback: float = 0.0, is_heavy: bool = false) -> void:
	damage = attack_damage
	knockback = attack_knockback
	heavy = is_heavy
	_already_hit.clear()
	_active = true
	set_deferred("monitoring", true)


## Liga o crítico de quem bate ([param chance] 0 = nunca).
func set_crit(chance: float, bonus: float) -> void:
	crit_chance = chance
	crit_bonus = bonus


func deactivate() -> void:
	_active = false
	set_deferred("monitoring", false)


## O hitbox está ligado (fase ativa de um golpe).
func is_active() -> bool:
	return _active


## Troca a forma pela área [param box] (relativa aos pés do dono, olhando
## para a direita): é o que a arma varre no desenho do golpe. Retângulo vazio
## volta à forma da cena.
func use_box(box: Rect2) -> void:
	_box = box
	_apply_shape()


func save_state() -> Dictionary:
	return {
		"active": _active, "damage": damage, "knockback": knockback, "heavy": heavy,
		"affliction": affliction, "knockdown": knockdown, "launch": launch, "juggle": juggle, "hit": _already_hit.duplicate(), "box": _box,
	}


func load_state(state: Dictionary) -> void:
	damage = state["damage"]
	knockback = state["knockback"]
	heavy = state["heavy"]
	affliction = state["affliction"]
	knockdown = state.get("knockdown", false)
	launch = state.get("launch", 0.0)
	juggle = state.get("juggle", 0.0)
	_already_hit.assign(state["hit"])
	_active = state["active"]
	_box = state.get("box", Rect2())
	_apply_shape()
	set_deferred("monitoring", _active)


## Quem responde pelo golpe (origem do empurrão e do dano).
func get_attacker() -> Node:
	return attacker if attacker != null else owner


## Posiciona o hitbox do lado para onde o dono está virado, na altura do corpo.
func aim(screen_dir: Vector2) -> void:
	_side = -1.0 if screen_dir.x < 0.0 else 1.0
	_apply_shape()


func _apply_shape() -> void:
	if _shape_node == null:
		return
	# A troca da forma espera o fim do passo: pode ser pedida de dentro de um
	# sinal da física (quem apanha no meio do golpe sai do estado de ataque).
	if not _box.has_area():
		position = Vector2(_side * reach, 0.0) + SideView.CHEST
		if _wanted_shape != _scene_shape:
			_wanted_shape = _scene_shape
			_shape_node.set_deferred(&"shape", _scene_shape)
		return
	var center := _box.get_center()
	position = Vector2(_side * center.x, center.y)
	if _box_shape == null:
		_box_shape = RectangleShape2D.new()
	_box_shape.size = _box.size
	if _wanted_shape != _box_shape:
		_wanted_shape = _box_shape
		_shape_node.set_deferred(&"shape", _box_shape)


func _on_area_entered(area: Area2D) -> void:
	var hurtbox := area as Hurtbox
	if hurtbox == null or hurtbox.owner == get_attacker() or hurtbox in _already_hit:
		return
	# Inimigos da mesma facção não se ferem.
	var striker := get_attacker() as Enemy
	var struck := hurtbox.owner as Enemy
	if striker != null and struck != null and striker.faction == struck.faction:
		return
	_already_hit.append(hurtbox)
	# O crítico é sorteado por alvo: o dano deste acerto sobe só enquanto
	# ele é entregue, e o golpe volta ao normal para o próximo alvo.
	var base := damage
	crit_tier = HeroStats.roll_crit(crit_chance) if damage > 0 else 0
	damage = HeroStats.crit_amount(base, crit_tier, crit_bonus)
	var landed := hurtbox.receive_hit(self)
	damage = base
	crit_tier = 0
	if landed:
		hit_landed.emit(hurtbox)
