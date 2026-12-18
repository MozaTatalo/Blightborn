class_name Enemy
extends CharacterBody2D
## Inimigo corpo a corpo básico.
##
## Mesmo desenho do [Hero]: orquestrador fino, comportamento nos estados da
## [StateMachine] (Spawn, Idle, Chase, Attack, Stagger, Dead), dano nos
## componentes, visual escutando [signal animation_requested]. Variações de
## inimigo trocam os números exportados ou os estados.

signal animation_requested(animation: StringName)
signal died(enemy: Enemy)
## Um golpe especial de chefe fez efeito (ver [member EnemyMove.special]): a
## sala do servidor faz o que é dela (levantar os mortos).
signal special_cast(special: StringName)

## Marca no herói (meta) do quadro de física em que usou a última atadura: a
## cabeça dos inimigos lê para reagir ([EnemyBrain]).
const MENDED_META := &"mended_at"

## Animação em que o laço está esticado ([method is_pulling]).
const PULL_ANIMATION := &"spit_mid"
## O laço arrasta até esta distância (px) dos pés dele: ao alcance do machado.
const PULL_STOP := 58.0
const HANG_ANIMATION := &"hang"
## Enforcar (fase 2 do Carrasco): ergue o herói pela corda, segura no alto
## e dá o tranco. Desenhos da corda em [NooseRope].
const HOIST_ANIMATIONS: Array[StringName] = [&"hoist", &"hoist_hold", &"yank"]

## A última animação pedida ([method play_animation]).
var animation_now: StringName = &""

## Camada de física "enemy_hurtbox".
const ENEMY_HURTBOX_LAYER := 16
## Tempo (s) no ar antes de trocar para a animação de pulo/queda: descer um
## degrauzinho não conta.
## Tempo máximo (s) recuando para cuspir e espera (s) depois de desistir.
const BACK_OFF_LIMIT := 1.6
const BACK_OFF_REST := 2.5
const AIR_GRACE := 0.07
## Quantos Vigias atiram ao mesmo tempo no mesmo alvo.
const SHOOTERS := 1
## Fração do alcance horizontal com que nota quem está no andar de baixo.
const BELOW_REACH := 0.6
## Depois do salto para trás, o tiro fica pronto em no máximo este tempo (s).
const LEAP_SHOT_DELAY := 0.5
## Passo (px) com que mede o chão atrás antes do salto para trás, e a folga
## (px) que deixa até a beirada ou a parede.
const LEAP_STEP := 12.0
const LEAP_MARGIN := 26.0

## Facção: quem é de facções diferentes se ataca (a praga e os Saqueadores
## brigam entre si), e todos atacam o herói.
@export var faction: StringName = &"plague"
## Voz: qual jogo de sons ele usa (ver [EnemySounds]).
@export var voice: StringName = &"husk"
## Falas (chefes): o jogo de frases de [BossBarks]; vazio = calado. E a
## altura da cabeça, de onde a frase sobe.
@export var barks: StringName = &""
@export var bark_head: float = 150.0

## Quanto dura o nascer (sair do chão). Invulnerável e inofensivo nesse tempo.
@export var spawn_time: float = 0.8
## Com valor: antes de nascer fica à espera (animação "lurk", invulnerável)
## até um herói chegar a esta distância. É a entrada do Carrasco: pendurado
## na forca até alguém subir ao cadafalso.
@export var lurk_range: float = 0.0
## Entrada própria: com [member lurk_range], em vez de "spawn" toca esta
## animação ao sair da espera, por [member entrance_time] s (invulnerável).
## O "spawn" do Coveiro continua sendo sair da terra (golpe Cova).
@export var entrance_animation: StringName = &""
@export var entrance_time: float = 1.5
## Entrada andando: espera escondido neste ponto (relativo ao lugar dele) e,
## quando alguém chega, vem a pé até o lugar (animação "drag", a
## [member entrance_speed] px/s) antes da [member entrance_animation]. É a
## do Coveiro: sai de trás da torre arrastando um morto pela corda.
@export var entrance_from: Vector2 = Vector2.ZERO
@export var entrance_speed: float = 70.0
## Com valor: nesta fração da [member entrance_animation] ele arremessa o que
## vinha arrastando ([ThrownBody]), que derruba quem pegar e, onde cair,
## levanta como o primeiro morto da luta ([member RoomSpawn.thrown]).
@export_range(0.0, 1.0, 0.01) var entrance_throw: float = 0.0

@export_group("Movimento")
@export var move_speed: float = 46.0
@export var acceleration: float = 420.0
@export var friction: float = 650.0
@export var gravity: float = 980.0
@export var max_fall_speed: float = 540.0
## Velocidade do pulo (px/s) para alcançar o herói numa plataforma.
@export var jump_speed: float = 400.0
## Espera (s) entre um pulo e outro.
@export var jump_cooldown: float = 1.1
## Distância (px em tela) em que se afasta de outros inimigos.
@export var separation_radius: float = 28.0

@export_group("Ataque")
## Distância horizontal (px) do alvo para começar o golpe. Fica aquém do que
## a investida cobre ([member attack_lunge] x [member attack_active] mais o
## alcance da garra): ele arma o golpe de longe e fecha a distância no bote.
@export var attack_range: float = 60.0
## Diferença de altura (px) em que ainda considera o alvo ao alcance do golpe.
@export var height_tolerance: float = 22.0
@export var attack_damage: int = 12
## Antecipação: é o aviso para o jogador. Nunca zerar.
@export var attack_windup: float = 0.55
@export var attack_active: float = 0.16
## Recuperação: janela de punição do jogador.
@export var attack_recovery: float = 0.75
## Velocidade (px/s) do bote durante a fase ativa.
@export var attack_lunge: float = 300.0
@export var attack_knockback: float = 120.0
## O golpe derruba o herói (cai de costas) mesmo com ele no chão. No ar,
## qualquer golpe derruba.
@export var attack_knocks_down: bool = false
## Laço (golpe especial &"lasso"): velocidade (px/s) com que o acertado é
## puxado PARA o inimigo em vez de empurrado. 0 = não tem laço.
@export var pull_speed: float = 0.0
## Distância (px) que faz questão de manter do alvo quando não tem tiro
## pronto (o Vigia foge de quem chega perto). 0 = sem isso: chega para bater.
@export var keep_away: float = 0.0
## Quantos inimigos podem atacar ao mesmo tempo (os outros cercam e esperam).
@export var max_simultaneous_attackers: int = 2
## Repertório de golpes, do mais curto ao mais longo ([EnemyMove]). Vazio =
## um golpe só, feito dos números acima (chefes).
@export var moves: Array[EnemyMove] = []
## Virada de fase (chefes): ao cair abaixo de [member rage_below] da vida
## pela primeira vez, larga o que fazia e faz este golpe (o Carrasco aponta
## e os olhos acendem: começa a fase 2). Vazio = sem virada.
@export var rage_move: EnemyMove
@export_range(0.0, 1.0, 0.05) var rage_below: float = 0.5
## Fase 2 com outra folha de poses: depois da virada, cada animação daqui é
## trocada pela do valor (o Colosso do Portão anda e espera com o portão na
## frente: idle -> guard_idle).
@export var phase_animations: Dictionary[StringName, StringName] = {}
## Animações em que um escudo cobre a frente: golpe que chega pela frente e
## por baixo do alto do escudo não vale ([method blocks]). Vale também no
## boneco do cliente, que só sabe a animação.
@export var guard_animations: Array[StringName] = []
## Altura (px acima dos pés) do alto do escudo: quem bate de cima dele passa.
@export var guard_height: float = 130.0
## Temperamento: os pesos com que o [EnemyBrain] decide onde ficar. Vazio =
## perseguição simples (sem cabeça).
@export var temper: EnemyTemper

@export_group("Percepção")
## Distância (px) em que nota o herói. 0 = sempre sabe onde ele está (arena
## de ondas); nas salas do mundo cada um vigia o seu canto.
@export var aggro_range: float = 0.0
## Diferença de altura (px) em que ainda nota o herói.
@export var aggro_height: float = 84.0
## Desiste da perseguição quando o herói passa deste múltiplo das distâncias acima.
@export var leash_factor: float = 2.4
## Até quantos px abaixo dele ainda nota o alvo (andar de baixo) e desce
## atrás; 0 = só [member aggro_height], para cima e para baixo.
@export var aggro_below: float = 170.0
## Quanto ronda para cada lado de onde mora enquanto não nota ninguém (px).
@export var roam_radius: float = 0.0

@export_group("Dano recebido")
@export var stagger_time: float = 0.3
## Derrubado: tempo (s) caído no chão e tempo para se levantar. Quem é
## [member unflinching] (chefes) não cai.
@export var knockdown_time: float = 0.7
@export var getup_time: float = 0.5
## Quanto sai do chão (px/s) ao ser derrubado por um golpe que não lança.
@export var knockdown_pop: float = 190.0
## Peso para os deslocamentos de habilidade ([Displacement]): 0 leve,
## 1 médio, 2 pesado, 3 ninguém tira do lugar. Golpe só arrasta, puxa ou
## ergue quem pesa até a força dele.
@export_range(0, 3) var heft: int = 0
## Nunca é interrompido por golpe leve, nem fora do ataque (chefes).
@export var unflinching: bool = false
## Limite de golpes no ar (malabarismo): cada acerto com ele fora do chão soma
## [constant AIR_LOAD_LIGHT], [constant AIR_LOAD_HEAVY] ou [constant AIR_LOAD_SKILL].
## Chegou aqui, ele despenca, nenhum golpe o segura mais no ar até cair, e
## levanta invulnerável. A conta é do inimigo, então os 4 do grupo enchem a
## mesma. Zera quando ele toca o chão. Número provisório.
@export var air_limit: float = 20.0
## Postura: depois de começar um ataque, golpes leves machucam mas não o
## interrompem; só golpe pesado quebra. Obriga o jogador a ler o aviso e
## esquivar em vez de esmagar o botão.
@export var poise_while_attacking: bool = true
@export var blood_color: Color = Color(0.20, 0.24, 0.08)

@export_group("Recompensa")
## Experiência que o herói ganha ao matar este inimigo.
@export var xp_reward: int = 10

@onready var state_machine: StateMachine = get_node_or_null(^"StateMachine")
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hitbox: Hitbox = $Hitbox

## Peso dos golpes no ar para [member air_limit] (provisórios).
const AIR_LOAD_LIGHT := 1.0
const AIR_LOAD_HEAVY := 3.0
const AIR_LOAD_SKILL := 5.0
## Invulnerável (s) ao levantar depois de estourar o limite de golpes no ar.
const AIR_LIMIT_GETUP_GUARD := 0.6

## Lado para onde está virado: (1, 0) direita ou (-1, 0) esquerda.
var facing: Vector2 = Vector2.LEFT
## Soma dos golpes recebidos no ar desde que saiu do chão (ver [member air_limit]).
var air_load: float = 0.0
## Estourou o limite: está despencando e nada o segura no ar até cair.
var air_spent: bool = false
## Progresso da antecipação do golpe (0 a 1). O visual usa para telegrafar.
var windup_progress: float = 0.0
## Dados do último golpe recebido, lidos pelos estados Stagger e Dead.
var last_hit_direction: Vector2 = Vector2.ZERO
var last_hit_knockback: float = 0.0
var last_hit_heavy: bool = false
## Nível do crítico do último golpe recebido (0 = sem crítico).
var last_hit_crit: int = 0
## O último golpe derruba, e com quanto lança para cima (px/s; 0 = só o tombo).
var last_hit_knockdown: bool = false
var last_hit_launch: float = 0.0
## Malabarismo do último golpe (px/s; ver [member Hitbox.juggle]).
var last_hit_juggle: float = 0.0
## Fração da gravidade que vale agora: no malabarismo ele cai mais devagar,
## junto com o herói que o segura no ar.
var gravity_scale: float = 1.0
## Já quicou no chão neste malabarismo (o quique vale uma vez até cair de vez).
var floor_bounced: bool = false
## Este tombo já foi tirado do chão por um golpe que pega caído
## ([member SkillStrike.otg]); a vez volta quando ele se levanta.
var otg_spent: bool = false
## Sparring (Pátio de Treino): não procura ninguém nem ataca; só apanha e
## reage (sobe, voa, quica). A vida fica por conta de quem o põe na cena.
var sparring: bool = false
## Deslocamento do último golpe ([Displacement]), quem bateu e onde.
var last_hit_displace: Displacement
var last_hit_source: Node2D
var last_hit_source_hitbox: Hitbox
var last_hit_point: Vector2 = Vector2.ZERO
## Lado para o qual circula o alvo enquanto espera a vez (+1 ou -1).
var strafe_sign: float = 1.0
## Já notou o herói e está atrás dele (só importa com [member aggro_range]).
var alerted: bool = false
## Onde mora (posição global ao surgir): para onde volta ao desistir.
var home: Vector2 = Vector2.ZERO
## Onde o último golpe especial fez efeito (o morto arremessado caiu): quem
## ouve [signal special_cast] lê daqui.
var cast_point: Vector2 = Vector2.ZERO
## Com valor, este inimigo não nasce: entra na sala já voando com esta
## velocidade (foi arremessado, ver [ThrownBody]) e [member thrown_by] é
## quem o arremessou. Cai, fica no chão e se levanta como num tombo.
var thrown_in: Vector2 = Vector2.ZERO
## Mortos guardados na sala que ainda estão na terra (a sala do servidor
## mantém; -1 = ninguém contou). Com 0, o golpe &"exhume" não é escolhido.
var spare_dead: int = -1
## Condenado: nasce pendurado na forca (animação "hang"), apanha ali e só
## desce quando a Sentença do chefe o solta ([method cut_down]). Quem o mata
## pendurado cortou a corda antes.
var hanged: bool = false
## Pendurado de emboscada: despenca sozinho quando um herói chega a até
## tantos px (ver [member RoomSpawn.drop_range]).
var drop_range: float = 0.0
var thrown_by: Enemy
## Altura (y global) abaixo da qual o inimigo caiu para fora da sala (num
## poço que leva à sala vizinha): volta para o seu lugar em vez de cair
## para sempre. INF = sem limite.
var fall_floor: float = INF

## Enforcar ([member EnemyMove.special] &"hang"): o laço desta vez pendura
## quem pegar. [member noose_throw] vale do arremesso até o fim do golpe;
## [member noose_victim] é quem a corda pegou (só um por vez) e
## [member noose_outcome] diz como o último enforcamento acabou
## (ver [member HangedState.outcome]).
var noose_throw: bool = false
var noose_victim: Hero
var noose_outcome: StringName = &""
## Já virou de fase ([member rage_move]).
var raged: bool = false

## Boneco: só mostra o que o servidor manda (ver [method make_puppet]).
var puppet: bool = false
## Herói que deu o último golpe (quem leva o crédito do abate).
var last_attacker: Hero

## Quem persegue: um herói ou um inimigo de outra facção.
var _target: CharacterBody2D
var _jump_left: float = 0.0
var _drop_left: float = 0.0
## Espera (s) de cada golpe do repertório: id -> tempo que falta.
## Velocidade de saída (px/s) do último cuspe; viaja no retrato do online.
var spit_aim: Vector2 = Vector2.ZERO
var _back_off_time: float = 0.0
var _cooldowns: Dictionary[StringName, float] = {}
## Tempo (s) fora do chão e a animação de ar que está tocando ("" = nenhuma).
var _air_time: float = 0.0
var _air_animation: StringName = &""
var _legacy_move: EnemyMove
var _brain: EnemyBrain


## Área que o golpe alcança no desenho ([method ActorSheet.strike_box]), já
## no tamanho em que este inimigo aparece. Vazia se a folha não tem a medida.
func strike_box(animation: StringName = &"strike") -> Rect2:
	var visual := get_node_or_null(^"Visual") as SheetVisual
	if visual == null or visual.sheet_path == "":
		return Rect2()
	var sheet := ActorSheet.load_sheet(visual.sheet_path)
	var box := sheet.strike_box(animation)
	if box.size == Vector2.ZERO and animation != &"strike":
		box = sheet.strike_box(&"strike")
	return Rect2(box.position * visual.scale, box.size * visual.scale)


## Vira boneco de um inimigo que vive no servidor: sem regras, sem corpo,
## sem vida própria. Continua sendo acertável, só para o golpe do herói
## local ter som e peso na hora; o dano de verdade vem do servidor.
## Chame antes de pôr o nó na cena.
func make_puppet() -> void:
	puppet = true
	get_node(^"StateMachine").free()
	collision_layer = 0
	collision_mask = 0
	(get_node(^"Hurtbox") as Hurtbox).health = null


func _ready() -> void:
	if barks != &"":
		BossBarks.attach(self, barks, bark_head)
	if not guard_animations.is_empty():
		hurtbox.blocker = blocks
		hurtbox.hit_blocked.connect(_on_hit_blocked)
	if puppet:
		hurtbox.hit_received.connect(_on_hit_received)
		hitbox.aim(facing)
		return
	Scope.join(self, &"enemies")
	strafe_sign = 1.0 if randf() < 0.5 else -1.0
	hurtbox.hit_received.connect(_on_hit_received)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	# O golpe também alcança inimigos; o [Hitbox] poupa os da mesma facção.
	hitbox.collision_mask |= ENEMY_HURTBOX_LAYER
	hitbox.aim(facing)
	home = global_position
	# Os golpes com espera não saem todos juntos quando o bando acorda.
	for move: EnemyMove in repertoire():
		if move.cooldown > 0.0:
			_cooldowns[move.id] = randf_range(0.0, move.cooldown)


# --- Ajudantes usados pelos estados -----------------------------------------

## [code]true[/code] se existe um alvo vivo para perseguir (herói ou inimigo
## de outra facção) e, tendo [member aggro_range], se ele já foi notado e
## ainda não despistou. Com vários na sala, fica com o que notou até
## perdê-lo e então escolhe o mais perto.
func has_target() -> bool:
	if sparring:
		alerted = false
		return false
	if is_instance_valid(_target) and (_is_dead(_target) or not _target.is_inside_tree()):
		_target = null
	if is_instance_valid(_target) and _target is Hero and (_target as Hero).unseen:
		_target = null
	if is_instance_valid(_target) and aggro_range > 0.0 and not _in_sight(_target, leash_factor):
		_target = null
	if not is_instance_valid(_target):
		_target = _nearest_target()
	alerted = is_instance_valid(_target)
	return alerted


func _in_sight(body: Node2D, reach: float) -> bool:
	var offset := body.global_position - global_position
	if offset.y > aggro_height * reach:
		# Alvo no andar de baixo (pedido do Italo, 2026-12-09): quem está em
		# cima vê quem passa embaixo, mais de perto, e desce atrás dele.
		return absf(offset.x) <= aggro_range * BELOW_REACH * reach and offset.y <= aggro_below * reach
	return absf(offset.x) <= aggro_range * reach and absf(offset.y) <= aggro_height * reach


static func _is_dead(body: Node) -> bool:
	return (body.get(&"health") as HealthComponent).is_dead


func _nearest_target() -> CharacterBody2D:
	var best: CharacterBody2D = null
	var best_distance := INF
	var candidates: Array[Node] = []
	candidates.append_array(Scope.nodes(self, &"hero"))
	for node: Node in Scope.nodes(self, &"enemies"):
		if node is Enemy and (node as Enemy).faction != faction:
			candidates.append(node)
	# O que o grupo defende numa missão: só a praga vai atrás.
	if faction == &"plague":
		candidates.append_array(Scope.nodes(self, MissionWard.GROUP))
	for node: Node in candidates:
		var body := node as CharacterBody2D
		if body == null or _is_dead(body):
			continue
		if aggro_range > 0.0 and not _in_sight(body, 1.0):
			continue
		var distance := global_position.distance_squared_to(body.global_position)
		if distance < best_distance:
			best_distance = distance
			best = body
	return best


## O que o grupo defende na sala (a pira), de pé; null se não há.
func ward() -> MissionWard:
	for node: Node in Scope.nodes(self, MissionWard.GROUP):
		var found := node as MissionWard
		if found != null and not found.health.is_dead:
			return found
	return null


## Quem está perseguindo (null sem alvo).
func target() -> CharacterBody2D:
	return _target if is_instance_valid(_target) else null


## Vetor (em tela) até o alvo. Chame só se [method has_target].
func to_target() -> Vector2:
	return _target.global_position - global_position


## Posição (em tela) do alvo. Chame só se [method has_target].
func target_position() -> Vector2:
	return _target.global_position


## O alvo está pisando em algum lugar (não no meio de um pulo).
func target_grounded() -> bool:
	if _target is Hero:
		return (_target as Hero).grounded
	return true if _target is MissionWard else _target.is_on_floor()


## Pula, se estiver no chão e o último pulo já tiver passado.
func try_jump() -> bool:
	if not is_on_floor() or _jump_left > 0.0:
		return false
	velocity.y = -jump_speed
	_jump_left = jump_cooldown
	return true


## Desce pela plataforma em que está pisando.
func drop_through() -> void:
	collision_mask &= ~SideView.PLATFORM_LAYER
	_drop_left = 0.3


## Está pisando num andaime (plataforma que dá para descer atravessando).
func on_platform() -> bool:
	for index: int in get_slide_collision_count():
		var collision := get_slide_collision(index)
		var body := collision.get_collider() as CollisionObject2D
		if body != null and collision.get_normal().y < -0.5 and body.collision_layer & SideView.PLATFORM_LAYER != 0:
			return true
	return false


## Para que lado fica a beirada mais próxima do chão em que pisa (-1, +1), ou
## 0 se não achou nenhuma até [param reach] px. Empate vai para [param prefer].
## Serve para descer de um degrau: anda até a beirada e cai.
func nearest_ledge(prefer: float, reach: float = 260.0) -> float:
	const STEP := 12.0
	var space := get_world_2d().direct_space_state
	var feet := global_position + Vector2(0.0, -6.0)
	var best := 0.0
	var best_distance := INF
	for side: float in [prefer, -prefer]:
		var distance := STEP
		while distance <= reach:
			var probe := feet + Vector2(side * distance, 0.0)
			# Parede no caminho: por aqui não se chega a beirada nenhuma.
			if space.intersect_ray(PhysicsRayQueryParameters2D.create(feet, probe, 1)):
				break
			var below := PhysicsRayQueryParameters2D.create(probe, probe + Vector2(0.0, 20.0), 1 | SideView.PLATFORM_LAYER)
			if not space.intersect_ray(below):
				if distance < best_distance:
					best_distance = distance
					best = side
				break
			distance += STEP
	return best


## Empurrão (em tela) para longe de inimigos próximos, para não empilhar.
func separation() -> Vector2:
	var push := Vector2.ZERO
	for node: Node in Scope.nodes(self, &"enemies"):
		var other := node as Enemy
		if other == null or other == self:
			continue
		var away := global_position - other.global_position
		var distance := away.length()
		if distance <= 0.01:
			# Exatamente no mesmo ponto (nasceram juntos): desempata pelo id.
			push.x += 1.0 if get_instance_id() > other.get_instance_id() else -1.0
		elif distance < separation_radius:
			push += away / distance * (1.0 - distance / separation_radius)
	return push


## Há vaga para atacar agora? Limita quantos atacam juntos o mesmo herói.
func can_start_attack() -> bool:
	return _busy(&"enemy_attacking") < max_simultaneous_attackers


## Pode atirar agora? Cuspe: um do bando de cada vez. Lasca de osso: até
## [constant SHOOTERS] Vigia por vez no mesmo alvo (Italo, 2026-12-06:
## vários juntos davam dano demais); um não tira a vez do cuspe da Carcaça.
func _spit_slot() -> bool:
	var shards := shoots_shards()
	var busy := 0
	for node: Node in Scope.nodes(self, &"enemy_spitting"):
		var other := node as Enemy
		if other._target == _target and other.shoots_shards() == shards:
			busy += 1
	return busy < (SHOOTERS if shards else 1)


func _busy(group: StringName) -> int:
	var busy := 0
	for node: Node in Scope.nodes(self, group):
		if (node as Enemy)._target == _target:
			busy += 1
	return busy


# --- Repertório de golpes -----------------------------------------------------

## Os golpes que este inimigo sabe. Sem repertório, um golpe só com os
## números de [code]attack_*[/code].
func repertoire() -> Array[EnemyMove]:
	if not moves.is_empty():
		return moves
	if _legacy_move == null:
		_legacy_move = EnemyMove.new()
		_legacy_move.id = &"attack"
		_legacy_move.max_range = attack_range
		_legacy_move.engage = attack_range * 0.8
		_legacy_move.active = attack_active
		_legacy_move.lunge = attack_lunge
	return [_legacy_move]


## O golpe certo para o alvo a [param offset] (vetor até ele), ou
## [code]null[/code] se nenhum cabe agora: fora da faixa, em espera ou sem
## vaga. De perto a garra, a meia distância o bote, de longe o cuspe; só um
## do bando cospe de cada vez.
func pick_move(offset: Vector2) -> EnemyMove:
	var distance := absf(offset.x)
	var ratio := float(health.current_health) / float(maxi(health.max_health, 1))
	# Quem escolhe por nota ([member EnemyTemper.scores_moves]) junta todos
	# os que cabem; os outros ficam com o primeiro.
	var brain := mind()
	var scored := brain != null and temper.scores_moves
	var fitting: Array[EnemyMove] = []
	for move: EnemyMove in repertoire():
		if ratio < move.health_above or ratio > move.health_below:
			continue
		if (move.special == &"exhume" or move.special == &"raise_dead") and spare_dead == 0:
			continue  # nenhum morto guardado para arrancar ou levantar
		if move.special == &"bury_ward":
			if move_ready(move) and ward() != null:
				return move
			continue
		# A lasca voa em linha reta: o mínimo dela conta a distância de
		# verdade (acerta quem está embaixo, perto da beira).
		var gap := offset.length() if move.shard else distance
		if gap < move.min_range or distance > move.max_range or not move_ready(move):
			continue
		if absf(offset.y) > (move.height if move.height > 0.0 else height_tolerance):
			continue
		if move.spit and (not _spit_slot() or not _spit_clear()):
			continue
		# Chefe que escolhe por nota não espera vaga dos lacaios para bater.
		if not move.spit and not scored and not can_start_attack():
			continue
		if not scored:
			return move
		fitting.append(move)
	return brain.choose(fitting, offset) if scored else null


## A cabeça que decide onde ficar ([EnemyBrain]); null sem [member temper].
func mind() -> EnemyBrain:
	if _brain == null and temper != null and not puppet:
		_brain = EnemyBrain.new(self, temper)
	return _brain


## O tiro (cuspe ou lasca) do repertório, ou null se não atira.
func shot_move() -> EnemyMove:
	for move: EnemyMove in repertoire():
		if move.spit:
			return move
	return null


## Distância (px) em que se planta para o golpe de perto (0 = não tem).
func melee_engage() -> float:
	for move: EnemyMove in repertoire():
		if not move.spit and move.special == &"":
			return move.engage
	return 0.0


## Nada sólido entre a boca e o alvo agora.
func shot_clear() -> bool:
	return _spit_clear()


## Há onde pisar a [param probe] px para o lado [param side] (-1 ou +1)?
## No ar, responde que sim (deixa cair).
func floor_ahead(side: float, probe: float = 14.0) -> bool:
	if not is_on_floor():
		return true
	var from := global_position + Vector2(side * probe, -4.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, 22.0), collision_mask)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## Há parede a até [param probe] px para o lado [param side]?
func wall_ahead(side: float, probe: float = 18.0) -> bool:
	var from := global_position + Vector2(0.0, -14.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(side * probe, 0.0), 1)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


## Boneco de um inimigo do servidor: a animação [param animation] acabou de
## começar (a anterior era [param previous]); solta, só de desenho, a onda ou
## os torrões que o golpe de verdade soltou lá. Tudo sai de números fixos do
## golpe, por isso nada disso viaja pela rede.
func echo_cast(animation: StringName, previous: StringName) -> bool:
	for move: EnemyMove in moves:
		if move.wave_range > 0.0 and move.animation != &"" and animation == StringName("%s_strike" % move.animation):
			GroundWave.cast(self, move, true)
			return true
		if move.clods <= 0:
			continue
		if move.special == &"burrow" and animation == &"spawn" and previous == &"burrow":
			DirtClod.burst(self, move, true)
			return true
		if (move.special == &"dirt_toss" or move.special == &"bury_ward") and animation == &"spit_mid":
			DirtClod.volley(self, move, true)
			return true
	return false


## Tem cuspe ou tiro no repertório (o aviso dele é de outra cor).
func spits() -> bool:
	for move: EnemyMove in moves:
		if move.spit:
			return true
	return false


## Atira lascas de osso ([BoneShard]) em vez de cuspir ([AcidSpit]).
func shoots_shards() -> bool:
	for move: EnemyMove in repertoire():
		if move.spit:
			return move.shard
	return false


## Diferença de altura (px) de onde ainda atira (0 = não atira).
func shot_height() -> float:
	for move: EnemyMove in repertoire():
		if move.spit:
			return move.height if move.height > 0.0 else height_tolerance
	return 0.0


## Tamanho da gota que este inimigo cospe (o do cuspe do seu repertório).
func spit_scale() -> float:
	for move: EnemyMove in repertoire():
		if move.spit:
			return move.spit_scale
	return 1.0


## Nada sólido entre a boca e o alvo (andaime não conta: a gota atravessa).
func _spit_clear() -> bool:
	var side := -1.0 if to_target().x < 0.0 else 1.0
	var from := BoneShard.muzzle_of(self, side) if shoots_shards() else AcidSpit.mouth_of(self, side)
	var query := PhysicsRayQueryParameters2D.create(from,
		target_position() + Vector2(0.0, -AcidSpit.AIM_HEIGHT), 1)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func move_ready(move: EnemyMove) -> bool:
	return _cooldowns.get(move.id, 0.0) <= 0.0


## Começa a espera do golpe [param move] (chamado quando ele sai).
func rest_move(move: EnemyMove) -> void:
	if _brain != null:
		_brain.note_move(move)
	if move.cooldown > 0.0:
		_cooldowns[move.id] = move.cooldown * randf_range(0.85, 1.25)


## Distância (px) do alvo em que quer ficar, estando a [param distance]
## dele. Com o cuspe pronto e ainda longe, para onde está e cospe antes de
## chegar. Com vaga para bater: a distância do golpe corpo a corpo mais longo
## que está pronto (o bote; senão chega para a garra). Sem vaga: recua para
## onde o cuspe alcança, ou só espera a vez.
func stand_off(has_slot: bool, distance: float) -> float:
	var close := attack_range * 0.8
	var far := 0.0
	var found := false
	for move: EnemyMove in repertoire():
		if move.spit:
			far = move.engage
			if move_ready(move) and distance >= move.min_range and _spit_slot():
				return clampf(distance, move.min_range + 8.0, move.max_range - 8.0)
		elif move_ready(move) or not found:
			close = move.engage
			found = true
	# Atirador: sem tiro pronto, mantém distância em vez de chegar para bater.
	if keep_away > 0.0:
		return keep_away
	if has_slot:
		return close
	return far if far > 0.0 else close * 2.2


## Abre espaço para cuspir: com o cuspe pronto e o alvo perto demais, devolve
## a distância (px) para onde recuar; 0 quando não é o caso. Enquanto recua
## não bate. Se não consegue abrir espaço em [constant BACK_OFF_LIMIT] (alvo
## colado, parede atrás), desiste por [constant BACK_OFF_REST] e volta a bater.
func back_off(distance: float, delta: float) -> float:
	for move: EnemyMove in repertoire():
		if not move.spit or not move_ready(move) or not _spit_slot():
			continue
		if distance >= move.min_range:
			break
		_back_off_time += delta
		if _back_off_time > BACK_OFF_LIMIT:
			_cooldowns[move.id] = BACK_OFF_REST
			break
		return move.min_range + 12.0
	_back_off_time = 0.0
	return 0.0


## Salta para trás (longe de onde está virado) a [param speed] px/s e deixa
## o tiro pronto logo depois de pousar: o recuo da estocada do Vigia. O
## salto encolhe para caber no chão que há atrás: não se joga do alto nem
## bate de costas na parede.
func leap_back(speed: float) -> void:
	var back := -facing.x
	# Quanto o salto cheio anda no ar, e até onde há chão livre atrás.
	var full := speed * 2.0 * jump_speed * 0.55 / gravity
	var room := 0.0
	while room < full and floor_ahead(back, room + LEAP_STEP) and not wall_ahead(back, room + LEAP_STEP):
		room += LEAP_STEP
	if room < full:
		speed *= maxf(room - LEAP_MARGIN, 0.0) / full
	velocity = Vector2(back * speed, -jump_speed * 0.55)
	play_animation(&"leap")
	Vfx.dust(global_position, 4)
	for move: EnemyMove in repertoire():
		if move.spit:
			_cooldowns[move.id] = minf(_cooldowns.get(move.id, 0.0), LEAP_SHOT_DELAY)


## Velocidade para andar para o lado de [param screen_dir], mantendo a queda.
func velocity_toward(screen_dir: Vector2, speed: float) -> Vector2:
	return Vector2(SideView.run_speed(screen_dir, speed), velocity.y)


## Aplica a gravidade e move o corpo. Todo estado chama isto uma vez por
## quadro de física.
func step(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * gravity_scale * delta, max_fall_speed)
	move_and_slide()
	if global_position.y > fall_floor:
		global_position = home
		velocity = Vector2.ZERO
	_jump_left = maxf(_jump_left - delta, 0.0)
	if air_load > 0.0 and is_on_floor() and state_machine != null \
			and not state_machine.get_current_state_name() in [&"Knockdown", &"Held"]:
		_reset_air_load()
	_show_air(delta)
	for id: StringName in _cooldowns:
		_cooldowns[id] = maxf(_cooldowns[id] - delta, 0.0)
	if _drop_left > 0.0:
		_drop_left -= delta
		if _drop_left <= 0.0:
			collision_mask |= SideView.PLATFORM_LAYER


## Andando ou parado, troca a animação do chão pela do pulo ou da queda
## enquanto está no ar (os outros estados têm a pose deles).
func _show_air(delta: float) -> void:
	var state := state_machine.get_current_state_name() if state_machine != null else &""
	if state != &"Chase" and state != &"Idle":
		_air_time = 0.0
		_air_animation = &""
		return
	_air_time = 0.0 if is_on_floor() else _air_time + delta
	var want := &""
	if _air_time > AIR_GRACE:
		want = &"jump" if velocity.y < 0.0 else &"fall"
	if want == _air_animation:
		return
	# Pousou: volta a andar (ou a ficar parado, na ronda).
	var ground := &"chase" if state == &"Chase" or absf(velocity.x) > 4.0 else &"idle"
	_air_animation = want
	play_animation(want if want != &"" else ground)


func apply_friction(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, friction * delta)
	step(delta)


## Vira para o lado de [param screen_dir] (só o sinal de x importa).
func set_facing(screen_dir: Vector2) -> void:
	facing = SideView.side_of(screen_dir, facing)
	hitbox.aim(facing)


func play_animation(animation: StringName) -> void:
	if raged and phase_animations.has(animation):
		animation = phase_animations[animation]
	var pulled := is_pulling()
	animation_now = animation
	animation_requested.emit(animation)
	# O laço saiu da mão: a corda dali em diante ([LassoRope]).
	if is_pulling() and not pulled:
		LassoRope.attach(self)
	if animation == HANG_ANIMATION and not has_node(^"HangRope"):
		HangRope.attach(self)
	if animation in HOIST_ANIMATIONS and not has_node(^"NooseRope"):
		NooseRope.attach(self)


## Está com o laço esticado agora? Quem apanha nessa hora é puxado para ele
## (vale também para o boneco do cliente: só olha a animação).
## Pendurado na forca, à espera da Sentença.
func is_hanging() -> bool:
	return animation_now == HANG_ANIMATION and not health.is_dead


## A Sentença: a corda solta, ele despenca, levanta e vem.
func cut_down() -> void:
	if not is_hanging():
		return
	hanged = false
	last_hit_direction = Vector2.ZERO
	state_machine.transition_to(&"Knockdown", {"drop": true})


func is_pulling() -> bool:
	return pull_speed > 0.0 and animation_now == PULL_ANIMATION


## Até onde o laço arrasta (px à frente dos pés): no Enforcar, até embaixo
## do punho estendido ([constant NooseRope.HANG_X]).
func pull_stop() -> float:
	return NooseRope.HANG_X if noose_throw else PULL_STOP


## O laço que está no ar agora enforca quem pegar (e ainda não pegou ninguém)?
func hangs() -> bool:
	return noose_throw and noose_victim == null and is_pulling()


## A corda do Enforcar pegou [param hero]: primeiro ele é arrastado até a
## frente (como no laço comum), depois erguido ([member EnemyAttackState]).
func noose_caught(hero: Hero) -> void:
	noose_victim = hero
	noose_outcome = &""


## O enforcado saiu da corda (cortada, largada, tranco, morte...).
func noose_released(hero: Hero, outcome: StringName) -> void:
	if hero != noose_victim:
		return
	noose_victim = null
	noose_outcome = outcome if outcome != &"" else &"dropped"


## Está segurando alguém pendurado na corda agora?
func is_hoisting() -> bool:
	return animation_now in HOIST_ANIMATIONS


## O golpe de [param hitbox] bate no escudo? Só com a guarda erguida
## ([member guard_animations]), vindo da frente e abaixo do alto do escudo:
## pela costas ou pulando por cima, passa.
func blocks(hitbox: Hitbox) -> bool:
	if not animation_now in guard_animations or health.is_dead:
		return false
	var attacker := hitbox.get_attacker() as Node2D
	var from := attacker.global_position if attacker != null else hitbox.global_position
	if signf(from.x - global_position.x) != signf(facing.x):
		return false
	return hitbox.global_position.y > global_position.y - guard_height


func _on_hit_blocked(hitbox: Hitbox) -> void:
	var point := Vector2(global_position.x + facing.x * 40.0, hitbox.global_position.y)
	Vfx.sparks(point, Vector2(-facing.x, -0.3), 10)
	Sfx.play(&"hit_armor", -4.0, randf_range(0.8, 0.95))


# --- Reações a componentes --------------------------------------------------

func _on_hit_received(source_hitbox: Hitbox) -> void:
	last_hit_knockback = source_hitbox.knockback
	last_hit_heavy = source_hitbox.heavy
	last_hit_crit = source_hitbox.crit_tier
	last_hit_knockdown = source_hitbox.knockdown or source_hitbox.launch > 0.0
	last_hit_launch = source_hitbox.launch
	last_hit_juggle = source_hitbox.juggle
	var source := source_hitbox.get_attacker() as Node2D
	last_hit_displace = source_hitbox.displace
	last_hit_source = source
	last_hit_source_hitbox = source_hitbox
	last_hit_point = source_hitbox.global_position
	last_hit_direction = source.global_position.direction_to(global_position) if source else Vector2.ZERO
	if puppet:
		return
	if source is Hero:
		last_attacker = source as Hero
	if source_hitbox.affliction != &"":
		Affliction.apply(self, health, source_hitbox.affliction)


## Faíscas, sangue e número de um golpe recebido. [param tint] com alfa
## zero = golpe comum; senão é dano de um mal (sangramento, queimadura).
## [param crit]: nível do crítico (0 a 3), cada um com cor própria e maior.
func show_hit(amount: int, direction: Vector2, heavy: bool, tint: Color = Color(0, 0, 0, 0), crit: int = 0) -> void:
	if tint.a > 0.0:
		Vfx.damage_number(global_position, amount, tint)
		return
	var chest := global_position + Vector2(0, -12)
	# Golpe de quem pôs fogo nele: a faísca sai da cor do fogo (local e online,
	# o corpo já está aceso quando o acerto chega).
	var element := &"fire" if get_node_or_null(^"BurningFx_back") != null else &""
	Vfx.sparks(chest, direction, (8 if heavy else 4) + 4 * crit, element)
	Vfx.blood(chest, direction, 12 if heavy else 6, blood_color)
	if crit > 0:
		Vfx.crit_number(global_position, amount, crit)
	else:
		Vfx.damage_number(global_position, amount, Color(0.93, 0.88, 0.74), heavy)


func _on_damaged(amount: int, source: Node) -> void:
	if source is Affliction:
		# Sangramento e queimadura corroem sem interromper nem empurrar.
		show_hit(amount, Vector2.ZERO, false, (source as Affliction).color())
		return
	var heavy := last_hit_heavy
	show_hit(amount, last_hit_direction, heavy, Color(0, 0, 0, 0), last_hit_crit)
	last_hit_crit = 0
	if health.is_dead:
		return
	if _try_rage():
		return
	if is_hanging():
		# Pendurado apanha sem reagir: nem tranco, nem tombo, nem arrasto.
		last_hit_displace = null
		last_hit_knockdown = false
		return
	var state := state_machine.get_current_state_name()
	var move := last_hit_displace
	last_hit_displace = null
	var juggle := last_hit_juggle
	last_hit_juggle = 0.0
	if _count_air_hit(state):
		return
	if state == &"Knockdown" and not _knocked_airborne() and not _air_free_hit() and not _take_otg():
		# Caído no chão (ou levantando): apanha, mas nada o levanta de novo.
		# É o que fecha o combo e impede repetir o lançador para sempre.
		last_hit_knockdown = false
		return
	if juggle > 0.0 and move == null and not last_hit_knockdown and state == &"Knockdown":
		# Golpe do combo aéreo num corpo que já está no ar: sobe de novo e
		# cai devagar, acompanhando quem bate (ver docs/04_Sistemas/Combate Aereo.md).
		state_machine.current_state.call(&"juggle", juggle, last_hit_source)
		return
	if move != null and move.moves(heft) and _displace(move):
		last_hit_knockdown = false
		return
	# Nas mãos de um golpe (arrastado, suspenso...): apanha sem se soltar.
	if state == &"Held":
		last_hit_knockdown = false
		return
	if last_hit_knockdown and not unflinching and state_machine.has_state(&"Knockdown"):
		# Golpe que derruba passa por cima da postura; no chão ou no ar, cai de novo.
		last_hit_knockdown = false
		state_machine.transition_to(&"Knockdown")
		return
	# Já caído: apanha sem mudar de estado.
	if state == &"Knockdown":
		return
	var holds_poise := not heavy and (unflinching or (poise_while_attacking and state == &"Attack"))
	if not holds_poise:
		state_machine.transition_to(&"Stagger")


## Caiu abaixo de [member rage_below]: começa a virada de fase, por cima do
## que estiver fazendo (menos nascer e cair).
func _try_rage() -> bool:
	if rage_move == null or raged or puppet:
		return false
	if float(health.current_health) / float(health.max_health) >= rage_below:
		return false
	var state := state_machine.get_current_state_name()
	if state in [&"Spawn", &"Dead", &"Knockdown"]:
		return false
	raged = true
	last_hit_displace = null
	last_hit_knockdown = false
	state_machine.transition_to(&"Attack", {"move": rage_move})
	return true


## Soma o golpe no limite de golpes no ar. Verdadeiro quando o golpe não deve
## mais mexer no corpo: o limite estourou agora (ele despenca) ou já tinha
## estourado (apanha caindo, sem ser erguido de novo).
func _count_air_hit(state: StringName) -> bool:
	if _air_free_hit():
		return false
	if air_spent:
		last_hit_knockdown = false
		return true
	if is_on_floor() and state != &"Held":
		return false
	if last_hit_source_hitbox is StrikeArea and not last_hit_source_hitbox.basic:
		air_load += AIR_LOAD_SKILL
	else:
		air_load += AIR_LOAD_HEAVY if last_hit_heavy else AIR_LOAD_LIGHT
	if air_load < air_limit or not state_machine.has_state(&"Knockdown"):
		return false
	air_spent = true
	last_hit_knockdown = false
	state_machine.transition_to(&"Knockdown", {"drop": true})
	return true


## O último acerto não conta no limite do ar (F despertado).
func _air_free_hit() -> bool:
	return last_hit_source_hitbox is StrikeArea and (last_hit_source_hitbox as StrikeArea).strike.air_free


## O último acerto pega caído ([member SkillStrike.otg]) e este tombo ainda
## não gastou a vez: gasta e deixa o golpe tirar o corpo do chão.
func _take_otg() -> bool:
	if otg_spent or air_spent or not (last_hit_source_hitbox is StrikeArea):
		return false
	if not (last_hit_source_hitbox as StrikeArea).strike.otg:
		return false
	otg_spent = true
	return true


## Derrubado e ainda voando (não caído no chão).
func _knocked_airborne() -> bool:
	var current := state_machine.current_state
	return current != null and current.has_method(&"is_airborne") and bool(current.call(&"is_airborne"))


## Pisou no chão fora de um tombo: o malabarismo acabou, a conta zera.
func _reset_air_load() -> void:
	air_load = 0.0


## Entrega o corpo ao deslocamento [param move]. Falso se este inimigo não
## tem os estados para isso.
func _displace(move: Displacement) -> bool:
	if move.holds():
		if not state_machine.has_state(&"Held"):
			return false
		state_machine.transition_to(&"Held", {"move": move, "source": last_hit_source, "point": last_hit_point})
		return true
	if not state_machine.has_state(&"Knockdown"):
		return false
	var away := signf(last_hit_direction.x)
	var fling := Vector2.ZERO
	match move.kind:
		Displacement.Kind.PUSH:
			fling = Vector2(away * move.force, -knockdown_pop)
		Displacement.Kind.LIFT:
			fling = Vector2(away * last_hit_knockback * 0.25, -move.force)
		Displacement.Kind.SLAM:
			fling = Vector2(0.0, move.force)
	state_machine.transition_to(&"Knockdown", {"fling": fling, "bounce": move.bounce, "floor_bounce": move.floor_bounce})
	return true


func _on_died() -> void:
	state_machine.transition_to(&"Dead")
	# No servidor quem ganha a experiência é o cliente, avisado do abate.
	if not Net.is_server:
		HeroProgress.grant_xp(xp_reward)
	died.emit(self)
