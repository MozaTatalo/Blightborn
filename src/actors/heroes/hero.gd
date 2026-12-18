class_name Hero
extends CharacterBody2D
## Herói jogável.
##
## Jogo de plataforma em visão lateral: anda para os lados, pula e cai com
## gravidade ([method step] é o único lugar que move o corpo).
##
## O Hero é um orquestrador fino: guarda parâmetros e expõe ajudantes. O
## comportamento (andar, atacar, esquivar...) vive nos estados filhos da
## [StateMachine] e o dano vive nos componentes. Heróis específicos (com
## talentos e combos próprios) devem herdar esta cena ou trocar os dados.

## Pedido de animação. Quem desenha o herói (placeholder hoje, sprites amanhã)
## escuta este sinal; o herói não conhece a parte visual. O lado para onde
## ele olha está em [member facing].
signal animation_requested(animation: StringName)
## Um golpe do combo começou (o visual usa para animar a arma).
signal attack_started(attack: AttackData)
## Uma habilidade começou (a HUD mostra o nome; a suprema ganha entrada).
signal skill_started(skill: SkillData)
## Soltou a assinatura (Z segurado), com a batida das cargas gastas.
signal signature_started(skill: SkillData)
## Esquivou de um golpe no tempo certo.
signal perfect_dodge
## O herói subiu para [param level] (a HUD anuncia).
signal leveled_up(level: int)
signal died
## Soltou um acerto próprio (projétil, área). O servidor repassa aos outros
## jogadores, que desenham o mesmo efeito.
signal strike_released(strike: SkillStrike)

## Ações de entrada das quatro habilidades, na ordem dos degraus.
const SKILL_ACTIONS: Array[StringName] = [&"skill_1", &"skill_2", &"skill_3", &"skill_4"]
## Ações de entrada dos gestos, na ordem das casas de [member HeroData.emotes].
const EMOTE_ACTIONS: Array[StringName] = [&"emote_1", &"emote_2", &"emote_3", &"emote_4", &"emote_5"]

@export_group("Movimento")
## Velocidade andando (px/s).
@export var move_speed: float = 105.0
@export var acceleration: float = 900.0
@export var friction: float = 1100.0
## Quanto a corrida (dois toques na direção) multiplica [member move_speed].
@export_range(1.0, 3.0, 0.05) var sprint_multiplier: float = 1.65

@export_group("Pulo")
## Velocidade inicial do pulo (px/s). Com a gravidade padrão sobe ~70 px.
@export var jump_speed: float = 372.0
@export var gravity: float = 980.0
@export var max_fall_speed: float = 540.0
## Soltar o botão cedo corta a subida para esta fração (pulo curto).
@export_range(0.0, 1.0, 0.05) var jump_cut: float = 0.45
## Tempo (s) depois de sair da beirada em que ainda dá para pular.
@export var coyote_time: float = 0.1
## Fração da aceleração enquanto está no ar.
@export_range(0.0, 1.0, 0.05) var air_control: float = 0.8
## Tempo (s) atravessando a plataforma ao descer por ela.
@export var drop_time: float = 0.25
## Escada de mão: velocidade (px/s) de subir e descer, força do pulo ao
## soltar (fração do pulo normal) e tempo (s) sem agarrar de novo.
@export var climb_speed: float = 96.0
@export var ladder_jump: float = 0.8
@export var ladder_regrab: float = 0.22

@export_group("Esquiva")
@export var dodge_speed: float = 300.0
@export var dodge_duration: float = 0.28
@export var dodge_cooldown: float = 0.45


@export_group("Dano recebido")
## Duração do stagger ao levar dano.
@export var hurt_stun: float = 0.25
@export var hurt_knockback: float = 110.0
## Invulnerabilidade (s) depois de levar dano, para não ser preso num canto.
@export var hurt_mercy: float = 0.7

## Janela (s) depois de um golpe em que apertar uma habilidade ainda vale:
## ela sai e o dano do golpe volta (ver [method HeroState.try_skill_rescue]).
@export var skill_rescue: float = 0.15
@export_group("Derrubado")
## Tempo (s) caído de costas no chão antes de começar a levantar.
@export var knockdown_time: float = 0.5
## Tempo (s) levantando. Caído e levantando o herói não apanha.
@export var getup_time: float = 0.5
## Empurrão para trás (px/s) e salto (px/s) do golpe que derruba.
@export var knockdown_knockback: float = 170.0
@export var knockdown_pop: float = 190.0
## Invulnerabilidade (s) que sobra depois de ficar de pé.
@export var getup_mercy: float = 0.35

## Gravidade (fração) enquanto segura alguém no ar no combo aéreo.
const AIR_COMBO_GRAVITY := 0.55
## Tempo (s) depois da esquiva perfeita em que o Z sai como revide.
const RIPOSTE_WINDOW := 0.6
## Velocidade (px/s) do mergulho que leva o herói ao chão para soltar a
## habilidade pedida no meio do combo aéreo.
const SKILL_DIVE_SPEED := 760.0
## Altura da lanterna sobre os pés (cena do herói).
const LANTERN_Y := -28.0
## Segundos sem apanhar até a Recuperação de HP voltar a curar.
const REGEN_PAUSE := 5.0
## Tranco do Enforcar: dano como múltiplo do dano do Carrasco (provisório).
const YANK_DAMAGE := 1.6

## Códigos dos golpes direcionais: os lados (dois toques) são -1 e +1;
## cima e baixo são a seta segurada ao atacar.
const TAP_UP := 2
const TAP_DOWN := 3

@export_group("Combate")
## Golpes do combo básico, em ordem.
@export var combo: Array[AttackData] = []

@export_group("Mana")
## Mana ganha por ponto de dano causado com o combo básico.
@export var mana_per_damage: float = 0.45
## Mana ganha por ponto de dano recebido.
@export var mana_per_damage_taken: float = 0.3
@export var perfect_dodge_mana: float = 10.0

@onready var state_machine: StateMachine = $StateMachine
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hitbox: Hitbox = $Hitbox
@onready var input_buffer: InputBuffer = $InputBuffer
@onready var double_tap: DoubleTap = $DoubleTap
@onready var mana: ManaComponent = $ManaComponent

## Ficha do herói (quem é, classes, talentos). Sem ficha definida, usa o
## herói escolhido no [code]Profile[/code].
var data: HeroData
## Classe em uso (arma, números de combate, combo, habilidades). Sem classe
## definida, usa a escolhida no [code]Profile[/code] para este herói.
var hero_class: ClassData
## Bônus de talentos e provisões (ver [HeroStats]).
var stats: HeroStats
## Ficha fechada de um herói que não é o desta máquina (servidor, outros
## jogadores). Vazia = o herói do jogador local, lido ao vivo do
## [code]Profile[/code]. Defina antes de pôr o herói na cena.
var loadout: HeroLoadout
## Solta projéteis e áreas de golpe. O servidor desliga onde ainda não
## julga acertos; ver docs/04_Sistemas/Arquitetura Online.md.
var spawns_strikes: bool = true
## Ganha mana por conta própria. Numa sala do servidor o cliente desliga:
## lá o gasto é previsto na hora, mas o ganho só vale quando o servidor diz.
var gains_mana: bool = true
## Recurso próprio do herói e o "Z segurado" que o gasta (Brasa no Aurélio).
var signature: SignatureGauge = SignatureGauge.new()
## Já mergulhou (↓ + Z no ar) neste pulo: um mergulho por pulo, volta ao pisar.
var dive_spent: bool = false
## Golpes que se desbloqueiam na árvore (Italo, 2026-12-07), todos com o
## mesmo custo e na ordem que o jogador quiser: o corte de lado (dois toques,
## virando no meio do combo), ↑+Z e ↓+Z no meio do combo e o mergulho (↓+Z
## no ar). Chave
## de [HeroStats] de cada golpe direcional; sem o nó, o golpe não sai (no ar
## vira o golpe aéreo comum). O Modo Deus libera todos ([member moves_free]).
const UNLOCK_STATS: Dictionary[StringName, StringName] = {
	ClassData.SIDE: &"unlock_side", ClassData.UP: &"unlock_rising", ClassData.DOWN: &"unlock_stab", ClassData.DOWN_AIR: &"unlock_dive",
}
## Todos os golpes da árvore e todas as casas da assinatura liberados (Modo
## Deus, testes).
var moves_free: bool = false:
	set(value):
		moves_free = value
		refresh_signature_slots()
## O golpe em curso já aqueceu a assinatura (vale uma vez por golpe).
var _heated_swing: bool = false
## Quantos alvos do golpe em curso já deram mana (até [constant MANA_TARGETS]).
var _mana_hits: int = 0
## Quantos alvos de um mesmo golpe enchem a mana: numa sala abarrotada um
## pesado no meio do bando não enche a barra inteira de uma vez.
const MANA_TARGETS := 3

## Lado para onde o herói está virado: (1, 0) direita ou (-1, 0) esquerda.
## Golpes e habilidades saem sempre para esse lado.
var facing: Vector2 = Vector2.RIGHT

## Entrada do passo atual. O herói e os estados leem daqui, nunca do teclado
## (ver [HeroInput] e docs/04_Sistemas/Arquitetura Online.md).
var input := HeroInput.new()
## O próprio herói lê o teclado a cada passo. Desligado, alguém de fora
## chama [method tick] com a entrada (rede, teste).
var local_control: bool = true
## Sons, partículas e tremores (ver [HeroFeedback]).
var feedback: HeroFeedback
## Refazendo passos já vividos (correção da rede): a lógica roda, mas nada
## de som, partícula ou acerto novo sai disso.
var replaying: bool = false:
	set(value):
		replaying = value
		if feedback != null:
			feedback.muted = value
## Pés no chão depois do último movimento. Use isto em vez de
## [method CharacterBody2D.is_on_floor]: faz parte do momento salvo.
var grounded: bool = false

## Golpes direcionais da classe, já com os bônus (chaves de [ClassData]).
var directionals: Dictionary[StringName, AttackData] = {}
## Golpes do botão Forte (chaves [constant ClassData.HEAVY] a
## [constant ClassData.AIR_RISE]) e a corrente do Z no ar. Ver
## docs/04_Sistemas/Combate Aereo.md.
var heavies: Dictionary[StringName, AttackData] = {}
var air_combo: Array[AttackData] = []
## O golpe em curso já acertou alguém: abre o cancelamento (próximo golpe
## sem esperar a recuperação, pulo de perseguição). Errou, espera tudo.
var swing_connected: bool = false
## O golpe em curso aceita "cima" como pulo agora (cancelamento no acerto):
## o estado Attack liga, [method tick] lê no passo seguinte.
var jump_cancel_open: bool = false
## Seta para cima/baixo segurada quando o Forte foi apertado ([constant TAP_UP],
## [constant TAP_DOWN] ou 0): decide qual golpe forte sai.
var heavy_aim: int = 0
## Já saltou no ar cancelando um golpe neste pulo (um por pulo; volta ao pisar).
var air_jump_spent: bool = false
## Janela do revide (s): aberta por uma esquiva perfeita; nela o Z sai como
## o revide ([constant ClassData.RIPOSTE]) para o lado [member riposte_side].
var riposte_left: float = 0.0
var riposte_side: float = 0.0
## Habilidade pedida no meio do combo aéreo (casa, ou -1): o herói mergulha
## reto e ela sai no pouso (ver [method HeroState.try_skill_dive]).
var skill_dive: int = -1
## Golpes fortes e lançadores já usados neste combo: cada um sai uma vez até
## o herói voltar à guarda (parado ou andando no chão).
var combo_spent: Array[StringName] = []
## O combo em curso (acertos, nota, último alvo): o que as habilidades de
## combo leem. Ver [ComboMeter] e docs/04_Sistemas/Habilidades no Combo.md.
var combo_meter := ComboMeter.new()
## Habilidade em execução (o estado Skill liga e desliga), ou nada.
var current_skill: SkillData
## Já soltou uma habilidade neste pulo sem ter acertado ninguém (uma por
## pulo; com o combo valendo, no ar ela sai livre). Volta ao pisar.
var air_skill_spent: bool = false
## Habilidade de combo em curso no ar: o herói paira (a gravidade do combo
## aéreo vale também no estado Skill).
var skill_hover: bool = false
## Abrir num inimigo pesado demais para ser puxado: é o herói que vai até
## ele (o estado Skill leva e zera).
var pull_anchor: Node2D
## Fração da gravidade agora: no combo aéreo, depois de acertar, ele cai
## devagar junto com quem está segurando no ar.
var gravity_scale: float = 1.0
## Golpe direcional pedido neste passo, ou 0: -1/+1 são dois toques numa
## seta de lado; [constant TAP_UP]/[constant TAP_DOWN] são o ataque apertado
## segurando a seta para cima/baixo. Vale só neste passo: o estado Attack guarda.
var directional_tap: int = 0
## Golpe em execução (definido pelo estado Attack).
var current_attack: AttackData
## A animação em uso marca os passos nos quadros (ver [method ActorSheet.steps]):
## quem toca o som do passo é o visual, não o relógio do estado de andar.
## Segundos em que o visual ainda deixa vultos para trás (avanço de habilidade).
var afterimage_time: float = 0.0
## Salto só de desenho (px acima dos pés) e sua velocidade (px/s, + sobe).
## Habilidades como a Pira da Vila pulam só na tela: o corpo fica no chão
## onde começou, então não sobe em plataforma nem muda de andar.
var lift: float = 0.0
## A última animação pedida ([method play_animation]).
var animation_now: StringName = &""
var lift_speed: float = 0.0
## Segundos já passados na próxima animação pedida (o mergulho pousa direto
## no quadro do impacto). Quem pede a animação define e zera em seguida.
var animation_start: float = 0.0
## Boneco de outro jogador: o servidor avisa que a lâmina dele está acesa.
var remote_ablaze: bool = false
## Treino: habilidades não entram em recarga.
var free_skills: bool = false
var animated_steps: bool = false
## Já premiou a esquiva perfeita nesta esquiva (o estado Dodge zera).
var perfect_dodge_awarded: bool = false
## Dano não interrompe (habilidades do degrau III em diante ligam).
var unstoppable: bool = false

var _dodge_cooldown_left: float = 0.0
## Lado da corrida em curso (-1, +1) ou 0 se está só andando.
var _sprint_side: int = 0
## Recarga (s) que falta para cada habilidade, na ordem das casas.
var _skill_cooldowns: Array[float] = [0.0, 0.0, 0.0, 0.0]
## Aviso de habilidade negada no ar, por casa (s); ver [method deny_skill].
var _skill_denied: Array[float] = [0.0, 0.0, 0.0, 0.0]
const SKILL_DENIED_TIME := 0.35
var _mercy_left: float = 0.0
## Dano do último golpe que valeu, para [method undo_last_hit].
var _last_hit_damage: int = 0
## Mana ganha com esse mesmo golpe (devolvida junto, ver [method undo_last_hit]).
var _last_hit_mana: float = 0.0
## O golpe que acabou de valer derruba (anotado entre o acerto e o dano).
var _knockdown_hit: bool = false
## Recuperação de HP: segundos que faltam para voltar a curar depois de
## apanhar, e a fração de ponto de vida que já juntou.
var _regen_wait: float = 0.0
var _regen_carry: float = 0.0
var _coyote_left: float = 0.0
var _drop_left: float = 0.0
## Pisando numa escada em rampa neste passo (ver [method steer_stairs]).
var _on_stair: bool = false
## Tempo (s) sem poder agarrar escada de mão de novo (acabou de soltar).
var _ladder_block: float = 0.0
var _prev_buttons: int = 0
## Botões que o jogo pediu pelo jogador (ver [method request_emote]).
var _requested_buttons: int = 0
var _last_tick_frame: int = -10
## Acertos de um golpe esperando a hora de sair: { attack, strike, left }.
var _pending_strikes: Array[Dictionary] = []


func _enter_tree() -> void:
	if feedback == null:
		feedback = HeroFeedback.new(self)
	# Antes dos filhos ficarem prontos: eles leem estes números no _ready.
	if loadout != null:
		data = HeroRoster.find(loadout.hero_id)
		hero_class = data.find_class(loadout.class_id)
	if data == null:
		data = HeroRoster.find(Profile.selected_hero)
	if hero_class == null:
		hero_class = data.find_class(Profile.selected_class(data.id))
	stats = HeroStats.compute(data, loadout)
	_apply_data()
	# As trancas do mapa que ainda prendem este herói ([WorldKeys]).
	collision_mask |= loadout.lock_mask if loadout != null else WorldKeys.lock_mask(Profile.state)


func _ready() -> void:
	Scope.join(self, &"hero")
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	hitbox.hit_landed.connect(_on_hit_landed)
	attack_started.connect(func(_attack: AttackData) -> void:
		_heated_swing = false
		_mana_hits = 0
		swing_connected = false)
	perfect_dodge.connect(func() -> void: signature.flash())
	signature.changed.connect(func() -> void: feedback.signature_changed(signature.whole() > 0))
	hurtbox.hit_evaded.connect(_on_hit_evaded)
	hurtbox.hit_received.connect(_on_hit_received)
	mana.denied.connect(feedback.mana_denied)
	state_machine.manual_physics = true
	hitbox.aim(facing)
	double_tap.tapped.connect(_on_double_tap)
	if loadout != null:
		return
	HeroProgress.leveled_up.connect(_on_leveled_up)
	HeroProgress.tree_changed.connect(_on_tree_changed)


func _physics_process(delta: float) -> void:
	if local_control:
		var device := HeroInput.from_device()
		device.buttons |= take_requested_buttons()
		tick(device, delta)


## Um passo de física do herói com a entrada [param next]. É o único jeito
## de o herói avançar no tempo: quem chama pode ser o teclado (acima), o
## servidor com a entrada que veio da rede, ou o cliente refazendo passos.
func tick(next: HeroInput, delta: float) -> void:
	# Voltando de uma pausa (menu, diálogo), botão que já estava segurado
	# não conta como aperto novo.
	var frame := Engine.get_physics_frames()
	if frame - _last_tick_frame > 1:
		_prev_buttons = next.buttons
	_last_tick_frame = frame
	var pressed := next.buttons & ~_prev_buttons
	_prev_buttons = next.buttons
	input = next
	input_buffer.tick()
	# "Subir/Pular" (↑) também pula, menos onde ela tem outro serviço: no meio
	# do combo mira o golpe para cima e na escada só sobe (pedido do Italo:
	# da escada só se sai pulando com "Pular", o Espaço). Se o jogador puser a
	# mesma tecla nas duas ações, ali ela vale como ↑, não como pulo.
	var state := state_machine.get_current_state_name()
	var up_busy := (state == &"Attack" and not jump_cancel_open) or state == &"Climb" or state == &"ClimbTop"
	if pressed & HeroInput.UP and up_busy:
		pressed &= ~HeroInput.JUMP
	for action: StringName in HeroInput.PRESS_ACTIONS:
		if pressed & HeroInput.PRESS_ACTIONS[action]:
			input_buffer.press(action)
	if pressed & HeroInput.UP and not up_busy:
		input_buffer.press(&"jump")
	directional_tap = 0
	double_tap.tick()
	if pressed & HeroInput.LEFT:
		double_tap.tap(-1)
	elif pressed & HeroInput.RIGHT:
		double_tap.tap(1)
	# Cima e baixo não são dois toques: é a seta segurada na hora do ataque.
	if pressed & HeroInput.ATTACK and held_directional() != 0:
		directional_tap = held_directional()
	if pressed & HeroInput.HEAVY:
		heavy_aim = held_directional()
		if heavy_aim != 0:
			# Seta + Forte é golpe, não pulo.
			input_buffer.consume(&"jump")
	_tick_timers(delta)
	state_machine.physics_step(delta)
	_tick_strikes(delta)
	_apply_lift()


## Recuperação de HP: uma fração da vida máxima por segundo, que só corre
## depois de [constant REGEN_PAUSE] segundos sem apanhar (Italo, 2026-12-08).
## Só quem manda na vida (servidor, ou o jogo sem rede) cura; o cliente recebe.
func _tick_regen(delta: float) -> void:
	_regen_wait = maxf(_regen_wait - delta, 0.0)
	var rate := stats.regen() if stats != null else 0.0
	if rate <= 0.0 or not gains_mana or health.is_dead or _regen_wait > 0.0 \
			or health.current_health >= health.max_health:
		_regen_carry = 0.0
		return
	_regen_carry += rate * health.max_health * delta
	if _regen_carry >= 1.0:
		var whole := floori(_regen_carry)
		_regen_carry -= whole
		health.heal(whole)


func _tick_timers(delta: float) -> void:
	if grounded:
		dive_spent = false
		air_jump_spent = false
		air_skill_spent = false
	combo_meter.tick(delta)
	# A corrida dura enquanto a direção dos dois toques continuar apertada.
	if _sprint_side != 0 and signf(get_move_input().x) != float(_sprint_side):
		_sprint_side = 0
	_dodge_cooldown_left = maxf(_dodge_cooldown_left - delta, 0.0)
	riposte_left = maxf(riposte_left - delta, 0.0)
	# A queda lenta do combo aéreo só vale no meio dos golpes, no ar.
	var busy := state_machine.get_current_state_name()
	if grounded or not (busy == &"Attack" or (busy == &"Skill" and skill_hover)):
		gravity_scale = 1.0
	if state_machine.get_current_state_name() != &"Attack":
		jump_cancel_open = false
	_tick_regen(delta)
	for index: int in _skill_cooldowns.size():
		_skill_cooldowns[index] = maxf(_skill_cooldowns[index] - delta, 0.0)
		_skill_denied[index] = maxf(_skill_denied[index] - delta, 0.0)
	if _drop_left > 0.0:
		_drop_left -= delta
		if _drop_left <= 0.0:
			collision_mask |= SideView.PLATFORM_LAYER | SideView.STAIR_LAYER
	_ladder_block = maxf(_ladder_block - delta, 0.0)
	signature.tick(delta, input.held(HeroInput.ATTACK))
	if _mercy_left > 0.0:
		_mercy_left -= delta
		if _mercy_left <= 0.0:
			hurtbox.set_invulnerable(&"mercy", false)


# --- Ajudantes usados pelos estados -----------------------------------------

## Direção de movimento pedida pelo jogador: só esquerda/direita.
func get_move_input() -> Vector2:
	return Vector2(input.axis(), 0.0)


## Lado para onde mirar o golpe: o do movimento pedido. Pode ser zero
## (mantém o [member facing] atual).
func get_attack_aim() -> Vector2:
	return get_move_input()


## [code]true[/code] enquanto o herói corre (dois toques na direção, segurando).
func is_sprinting() -> bool:
	return _sprint_side != 0


## Seta para cima ou baixo segurada agora ([constant TAP_UP], [constant TAP_DOWN])
## ou 0. Com o ataque, vira o golpe direcional daquela seta.
func held_directional() -> int:
	if input == null:
		return 0
	var up := input.held(HeroInput.UP)
	var down := input.held(HeroInput.DOWN)
	if up == down:
		return 0
	return TAP_UP if up else TAP_DOWN


## Golpe direcional pedido em [param tap], ou [code]null[/code] se a classe não tem.
## Com [param airborne], baixo é o golpe para baixo do ar, se a classe tiver.
func directional_attack(tap: int, airborne: bool = false) -> AttackData:
	if airborne and tap == TAP_DOWN and directionals.has(ClassData.DOWN_AIR):
		# Um mergulho por pulo.
		return null if dive_spent or not has_move(ClassData.DOWN_AIR) else directionals[ClassData.DOWN_AIR]
	var key := directional_key(tap)
	return directionals.get(key) if has_move(key) else null


## Casas da assinatura: 1 de nascença + as liberadas na árvore (chave
## [code]signature_slots[/code]); o Modo Deus libera todas.
func refresh_signature_slots() -> void:
	if signature == null:
		return
	signature.set_unlocked(-1 if moves_free or stats == null else 1 + roundi(stats.value(&"signature_slots")))


## O golpe direcional [param key] ([ClassData]) já foi desbloqueado na árvore?
func has_move(key: StringName) -> bool:
	if moves_free or not UNLOCK_STATS.has(key):
		return true
	return stats != null and stats.value(UNLOCK_STATS[key]) > 0.0


## Chave ([ClassData]) do golpe direcional pedido em [param tap].
static func directional_key(tap: int) -> StringName:
	match tap:
		TAP_UP:
			return ClassData.UP
		TAP_DOWN:
			return ClassData.DOWN
		-1, 1:
			return ClassData.SIDE
	return &""


## Velocidade para andar para o lado de [param screen_dir] a [param speed],
## mantendo a queda ou a subida em que o herói já está.
func velocity_toward(screen_dir: Vector2, speed: float) -> Vector2:
	return Vector2(SideView.run_speed(screen_dir, speed), velocity.y)


## Avança o salto de desenho ([member lift]) com a gravidade; para no chão.
func step_lift(delta: float) -> void:
	if lift <= 0.0 and lift_speed <= 0.0:
		lift = 0.0
		lift_speed = 0.0
		return
	lift_speed -= gravity * delta
	lift += lift_speed * delta
	if lift <= 0.0:
		lift = 0.0
		lift_speed = 0.0


## Onde o herói aparece na tela: os pés mais o salto de desenho. É o que os
## outros jogadores recebem pela rede.
func drawn_position() -> Vector2:
	return global_position - Vector2(0.0, roundf(lift))


## Leva o desenho (e a lanterna) para a altura do salto de desenho.
func _apply_lift() -> void:
	var up := -roundf(lift)
	var visual := get_node_or_null(^"Visual") as Node2D
	if visual != null:
		visual.position.y = up
	var lantern := get_node_or_null(^"Lantern") as Node2D
	if lantern != null:
		lantern.position.y = LANTERN_Y + up


## Aplica a gravidade e move o corpo. Todo estado chama isto uma vez por
## quadro de física. [param with_gravity] falso = voo reto (esquiva).
func step(delta: float, with_gravity: bool = true) -> void:
	if with_gravity:
		velocity.y = minf(velocity.y + gravity * gravity_scale * delta, max_fall_speed)
	steer_stairs()
	move_and_slide()
	grounded = is_on_floor()
	_on_stair = false
	if grounded:
		for index: int in get_slide_collision_count():
			var floor_body := get_slide_collision(index).get_collider() as CollisionObject2D
			if floor_body != null and floor_body.collision_layer & SideView.STAIR_LAYER:
				_on_stair = true
	_coyote_left = coyote_time if grounded else maxf(_coyote_left - delta, 0.0)


## Desacelera para os lados até parar e move.
func apply_friction(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, friction * delta)
	step(delta)


## Acelera para os lados até a velocidade pedida pelo direcional e move.
## No ar o controle é mais frouxo.
func run(delta: float) -> void:
	var target := SideView.run_speed(get_move_input(), move_speed * (sprint_multiplier if is_sprinting() else 1.0))
	var rate := acceleration * (1.0 if grounded else air_control)
	velocity.x = move_toward(velocity.x, target, rate * delta)
	step(delta)


## Dá para pular agora? No chão ou logo depois de sair de uma beirada. Não há
## pulo no ar (o Pulo Duplo saiu, Italo, 2026-12-09).
func can_jump() -> bool:
	return grounded or _coyote_left > 0.0


func jump() -> void:
	velocity.y = -jump_speed
	_coyote_left = 0.0
	feedback.jumped()


## Soltou o botão no meio da subida: pulo curto.
func cut_jump() -> void:
	velocity.y = maxf(velocity.y, -jump_speed * jump_cut)


## Desce pela plataforma (ou escada) em que está pisando (não faz nada no chão firme).
func drop_through() -> void:
	collision_mask &= ~(SideView.PLATFORM_LAYER | SideView.STAIR_LAYER)
	_drop_left = drop_time


## Dá para agarrar uma escada de mão agora? (Não logo depois de soltar uma.)
func can_grab_ladder() -> bool:
	return _ladder_block <= 0.0


## Acabou de sair de uma escada de mão: um instante sem agarrar de novo,
## para "cima" ainda apertado não prender o herói de volta.
func block_ladder() -> void:
	_ladder_block = ladder_regrab


## Decide, antes de mover, se as escadas em rampa ([Stairs]) seguram o herói
## neste passo. Sem nada apertado, escada é chão: andou para o pé, sobe.
## Segurando "baixo", prefere o caminho de baixo: passa pelo pé sem subir, ou
## desce pelo alçapão de uma escada coberta. Quem já está na escada, fica.
func steer_stairs() -> void:
	if _drop_left > 0.0:
		return  # atravessando de propósito
	var down := input != null and input.held(HeroInput.DOWN)
	if not down or _on_stair:
		collision_mask |= SideView.STAIR_LAYER
		return
	if grounded and Stairs.covered_under(get_tree(), get_world_2d(), global_position) != null:
		# Passa pelo alçapão e pousa na rampa logo abaixo.
		collision_mask |= SideView.STAIR_LAYER
		collision_mask &= ~SideView.PLATFORM_LAYER
		_drop_left = drop_time
		return
	collision_mask &= ~SideView.STAIR_LAYER


## Vira para o lado de [param screen_dir]. Direção só de profundidade (ou
## zero) não muda o lado.
func set_facing(screen_dir: Vector2) -> void:
	facing = SideView.side_of(screen_dir, facing)
	hitbox.aim(facing)


## A lâmina está em chamas: uma habilidade de fogo está em execução.
func blade_ablaze() -> bool:
	if remote_ablaze:
		return true
	# Habilidade de fogo, ou golpe forte (a lâmina acende no Forte).
	return current_attack != null and current_attack.ablaze \
			and state_machine.get_current_state_name() in [&"Skill", &"Attack"]


## Área que a arma varre no desenho do golpe [param animation] (ver
## [method ActorSheet.strike_box]); vazia se a folha não tem a medida.
func strike_box(animation: StringName) -> Rect2:
	return ActorSheet.load_sheet(hero_class.sheet_path).strike_box(animation)


func play_animation(animation: StringName) -> void:
	animation_now = animation
	animation_requested.emit(animation)


## Pendurado pela corda do Carrasco (vale também no boneco dos outros jogadores).
func is_hanged() -> bool:
	return animation_now == &"hanged" or animation_now == &"hanged_cut"


## O tranco do Enforcar: ninguém soltou a tempo. Dano pesado e vai ao chão.
## Só quem manda na vida tira o dano; no cliente só cai (a vida chega do servidor).
func yank_noose(holder: Enemy) -> void:
	if gains_mana and holder != null and is_instance_valid(holder):
		_knockdown_hit = true
		health.take_damage(roundi(holder.attack_damage * YANK_DAMAGE), holder)
		if state_machine.get_current_state_name() != &"Hanged":
			return
	state_machine.transition_to(&"Knockdown", {"knockback_dir": -facing})


func can_dodge() -> bool:
	return _dodge_cooldown_left <= 0.0


## Está na janela de invulnerabilidade pós-dano.
func is_in_mercy() -> bool:
	return _mercy_left > 0.0


## Dá [param seconds] de invulnerabilidade (a mesma de depois de um dano).
func grant_mercy(seconds: float) -> void:
	if seconds <= 0.0:
		return
	_mercy_left = maxf(_mercy_left, seconds)
	hurtbox.set_invulnerable(&"mercy", true)


## Está caído ou levantando (derrubado por um golpe).
func is_down() -> bool:
	var state := state_machine.get_current_state_name()
	return state == &"Knockdown" or state == &"GetUp"


func start_dodge_cooldown() -> void:
	_dodge_cooldown_left = dodge_cooldown


## Dano de um golpe do Z: o peso escondido do golpe (o dano da ficha) vezes
## o Dano de Ataque do herói, e o bônus da Brasa queimada.
func attack_damage(attack: AttackData) -> int:
	return roundi(attack.damage * stats.attack_scale() * signature.damage_mult())


func attack_knockback(attack: AttackData) -> float:
	return attack.knockback


## Solta os acertos próprios de [param attack] (projéteis, áreas), cada um
## no seu tempo. Vale para o combo de classes à distância e para as batidas
## das habilidades.
## [param animation]: a que o herói está tocando, quando não é a do próprio
## golpe (no ar, na investida); a área dos acertos acompanha o desenho dela.
func release_strikes(attack: AttackData, animation: StringName = &"") -> void:
	if animation == &"":
		animation = attack.animation
	for strike: SkillStrike in attack.strikes:
		if strike.delay <= 0.0:
			_spawn_strike(attack, strike, animation)
		else:
			_pending_strikes.append({"attack": attack, "strike": strike, "left": strike.delay, "animation": animation})


## Conta o tempo dos acertos atrasados e solta os que chegaram na hora.
func _tick_strikes(delta: float) -> void:
	if _pending_strikes.is_empty():
		return
	var waiting: Array[Dictionary] = []
	for pending: Dictionary in _pending_strikes:
		pending["left"] = float(pending["left"]) - delta
		if float(pending["left"]) <= 0.0:
			_spawn_strike(pending["attack"], pending["strike"], pending.get("animation", &""))
		else:
			waiting.append(pending)
	_pending_strikes = waiting


## Habilidade no espaço [param index] (0 a 3), já no nível que o jogador
## comprou, ou [code]null[/code].
func skill_at(index: int) -> SkillData:
	if index >= hero_class.skills.size():
		return null
	var skill := hero_class.skills[index]
	if loadout != null:
		return skill.at_level(loadout.skill_level(skill))
	return skill.at_level(Profile.skill_level(data.id, hero_class.id, skill))


## Gesto da casa [param index] (0 a 4), ou [code]null[/code] se a tecla está vazia.
func emote_at(index: int) -> EmoteData:
	return data.emotes[index] if index >= 0 and index < data.emotes.size() else null


## Casa do gesto [param emote_id] na ficha (-1 = o herói não tem).
func emote_index(emote_id: StringName) -> int:
	for index: int in data.emotes.size():
		if data.emotes[index] != null and data.emotes[index].id == emote_id:
			return index
	return -1


## Está fazendo o gesto [param emote_id] agora?
func is_emoting(emote_id: StringName) -> bool:
	if state_machine.get_current_state_name() != &"Emote":
		return false
	var emote := emote_at(int(state_machine.current_state.save_state()["index"]))
	return emote != null and emote.id == emote_id


## O jogo aperta a tecla do gesto [param emote_id] pelo jogador (o mapa
## aberto faz o herói olhar o mapa). Entra na entrada do próximo passo como
## um aperto qualquer, então vale igual no servidor e para os outros
## jogadores. Com o gesto já em curso, o mesmo aperto encerra o gesto.
func request_emote(emote_id: StringName) -> void:
	var index := emote_index(emote_id)
	if index >= 0:
		_requested_buttons |= HeroInput.EMOTE_1 << index


## Os botões pedidos pelo jogo desde a última leitura. Quem monta a entrada
## do passo (teclado local ou a rede) soma estes aos do jogador.
func take_requested_buttons() -> int:
	var buttons := _requested_buttons
	_requested_buttons = 0
	return buttons


## Segundos que faltam para a habilidade da casa [param index] recarregar.
func skill_cooldown_left(index: int) -> float:
	return _skill_cooldowns[index] if index < _skill_cooldowns.size() else 0.0


## A habilidade da casa [param index] pode sair agora: recarregada, com mana
## e ainda não usada neste combo (as de uma vez por combo).
func skill_ready(index: int) -> bool:
	var skill := skill_at(index)
	return skill != null and skill_cooldown_left(index) <= 0.0 and mana.can_afford(skill.mana_cost()) \
		and not skill_spent(index)


## A habilidade da casa [param index] já saiu neste combo (só as de uma vez
## por combo; ver [member SkillData.once_per_combo]).
func skill_spent(index: int) -> bool:
	var skill := skill_at(index)
	return skill != null and skill.once_per_combo and combo_meter.has_spent(skill.id, skill.per_combo)


## A habilidade da casa [param index] como ela sairia agora: a versão da
## nota do combo, no Fecho ([member SkillData.by_grade]), e a forma de chão
## ou de ar ([member SkillData.air_form]).
func skill_now(index: int) -> SkillData:
	var skill := skill_at(index)
	return skill.for_grade(combo_meter.grade()).form(not grounded) if skill != null else null


## Segundos de aviso na HUD de que a habilidade da casa [param index] foi
## negada (apertada fora do chão).
func skill_denied_left(index: int) -> float:
	return _skill_denied[index] if index < _skill_denied.size() else 0.0


## A habilidade da casa [param index] foi apertada no ar: a HUD avisa.
func deny_skill(index: int) -> void:
	if index < _skill_denied.size():
		_skill_denied[index] = SKILL_DENIED_TIME


## Começa a contar a recarga da habilidade da casa [param index].
func start_skill_cooldown(index: int) -> void:
	var skill := skill_at(index)
	if skill != null and index < _skill_cooldowns.size() and not free_skills:
		_skill_cooldowns[index] = skill.cooldown() / stats.cooldown_divisor()


## Passa a ficha e os bônus para os nós da cena.
func _apply_data() -> void:
	var c := hero_class
	combo = _build_combo(c)
	directionals.clear()
	for key: StringName in c.directionals:
		directionals[key] = c.directionals[key]
	heavies.clear()
	for key: StringName in c.heavies:
		heavies[key] = c.heavies[key]
	air_combo.assign(c.air_combo)
	if signature.data != c.signature:
		signature.setup(c.signature)
	refresh_signature_slots()
	move_speed = c.move_speed
	(get_node(^"Visual") as SheetVisual).sheet_path = c.sheet_path
	var health_node := get_node(^"HealthComponent") as HealthComponent
	health_node.max_health = c.max_health + roundi(stats.value(&"max_health"))
	health_node.damage_taken_mult = stats.damage_taken_mult()
	var hit_node := get_node(^"Hitbox") as Hitbox
	hit_node.reach = c.reach
	hit_node.set_crit(stats.crit_chance(), stats.crit_damage())
	var hit_shape := get_node(^"Hitbox/Shape") as CollisionShape2D
	var circle := CircleShape2D.new()
	circle.radius = c.hit_radius
	hit_shape.shape = circle


## O combo da classe, com o giro final se o nó Quarto Golpe foi pego.
func _build_combo(source: ClassData) -> Array[AttackData]:
	var attacks: Array[AttackData] = []
	attacks.append_array(source.combo)
	if stats.value(&"combo_finisher") > 0.0:
		attacks.append_array(source.combo_finishers)
	return attacks


## Golpe do combo básico: Z no chão e no ar, direcionais e o botão Forte.
## Enche a mana e aquece a assinatura; habilidade não.
func is_basic_attack(attack: AttackData) -> bool:
	return attack != null and (attack in combo or attack in directionals.values() \
		or attack in heavies.values() or attack in air_combo)


## Golpe do combo ([param key] de [ClassData]) já usado neste combo?
func combo_has_spent(key: StringName) -> bool:
	return key in combo_spent


func spend_in_combo(key: StringName) -> void:
	if key not in combo_spent:
		combo_spent.append(key)


## O combo acabou (o herói voltou à guarda): tudo pode sair de novo.
func reset_combo() -> void:
	combo_spent.clear()


## O golpe é do Z (combo, direcionais, Z segurado): usa o Dano de Ataque.
## Senão é batida de uma das 4 habilidades: Dano Especial.
func _is_z_attack(attack: AttackData) -> bool:
	if is_basic_attack(attack):
		return true
	if signature.data == null:
		return false
	for tier: SkillData in signature.data.tiers:
		if tier != null and attack in tier.beats:
			return true
	return false


func _spawn_strike(attack: AttackData, strike: SkillStrike, animation: StringName = &"") -> void:
	if health.is_dead or replaying or not spawns_strikes:
		return
	var basic := is_basic_attack(attack)
	var mult := stats.attack_scale() if _is_z_attack(attack) else stats.special_scale()
	if animation == &"":
		animation = attack.animation
	var area := StrikeArea.spawn(self, strike, facing, roundi(strike.damage * mult * signature.damage_mult()),
		strike.knockback, hero_class.trail_color, false, strike_box(animation))
	area.basic = basic
	area.set_crit(stats.crit_chance(), stats.crit_damage())
	# Só o combo básico enche a mana; habilidade não se paga sozinha.
	var feeds_mana := basic
	area.hit_landed.connect(_on_strike_landed.bind(area, feeds_mana))
	if strike.shape == SkillStrike.Shape.BOLT:
		feedback.bolt_fired()
	strike_released.emit(strike)


func _gain_mana(amount: float) -> void:
	if not gains_mana:
		return
	mana.gain(amount * (1.0 + stats.mana_gain()))


# --- Salvar e restaurar um momento ---------------------------------------------

## Tudo que define o herói neste passo: onde está, o que está fazendo e
## quanto falta de cada tempo. Com isto e as entradas seguintes dá para
## refazer os passos e chegar ao mesmo lugar: é o que a correção da rede usa.
## Só a lógica entra aqui; animação, som e partícula ficam de fora.
func save_state() -> Dictionary:
	return {
		"position": global_position, "velocity": velocity, "facing": facing,
		"grounded": grounded, "collision_mask": collision_mask,
		"prev_buttons": _prev_buttons, "sprint_side": _sprint_side,
		"dodge_cooldown": _dodge_cooldown_left, "skill_cooldowns": _skill_cooldowns.duplicate(),
		"mercy": _mercy_left, "coyote": _coyote_left, "drop": _drop_left, "on_stair": _on_stair, "ladder_block": _ladder_block,
		"signature": signature.save_state(), "heated_swing": _heated_swing, "mana_hits": _mana_hits, "dive_spent": dive_spent,
		"current_attack": current_attack, "unstoppable": unstoppable,
		"swing_connected": swing_connected, "jump_cancel_open": jump_cancel_open, "heavy_aim": heavy_aim,
		"air_jump_spent": air_jump_spent, "riposte_left": riposte_left, "riposte_side": riposte_side,
		"skill_dive": skill_dive, "combo_spent": combo_spent.duplicate(), "gravity_scale": gravity_scale,
		"combo_meter": combo_meter.save_state(), "current_skill": current_skill,
		"air_skill_spent": air_skill_spent, "skill_hover": skill_hover,
		"perfect_dodge_awarded": perfect_dodge_awarded,
		"lift": lift, "lift_speed": lift_speed,
		"pending_strikes": _pending_strikes.duplicate(true),
		"health": health.current_health, "mana": mana.current,
		"state": state_machine.get_current_state_name(),
		"state_data": state_machine.current_state.save_state(),
		"input_buffer": input_buffer.save_state(), "double_tap": double_tap.save_state(),
		"hitbox": hitbox.save_state(), "hurtbox": hurtbox.save_state(),
	}


## Volta ao momento guardado por [method save_state]. Não toca som nem
## chama entrada/saída de estado: o herói simplesmente passa a estar lá.
func load_state(state: Dictionary) -> void:
	global_position = state["position"]
	velocity = state["velocity"]
	facing = state["facing"]
	grounded = state["grounded"]
	collision_mask = state["collision_mask"]
	# O corpo guarda por dentro se estava no chão; realinha com o momento salvo.
	if grounded and not is_on_floor():
		apply_floor_snap()
	_prev_buttons = state["prev_buttons"]
	_sprint_side = state["sprint_side"]
	_dodge_cooldown_left = state["dodge_cooldown"]
	_skill_cooldowns.assign(state["skill_cooldowns"])
	_mercy_left = state["mercy"]
	_coyote_left = state["coyote"]
	_drop_left = state["drop"]
	_on_stair = state.get("on_stair", false)
	_ladder_block = state.get("ladder_block", 0.0)
	signature.load_state(state.get("signature", {}))
	_heated_swing = state.get("heated_swing", false)
	_mana_hits = state.get("mana_hits", 0)
	dive_spent = state.get("dive_spent", false)
	current_attack = state["current_attack"]
	swing_connected = state.get("swing_connected", false)
	jump_cancel_open = state.get("jump_cancel_open", false)
	heavy_aim = state.get("heavy_aim", 0)
	air_jump_spent = state.get("air_jump_spent", false)
	riposte_left = state.get("riposte_left", 0.0)
	riposte_side = state.get("riposte_side", 0.0)
	skill_dive = state.get("skill_dive", -1)
	combo_spent.assign(state.get("combo_spent", []))
	gravity_scale = state.get("gravity_scale", 1.0)
	combo_meter.load_state(state.get("combo_meter", {}))
	current_skill = state.get("current_skill")
	air_skill_spent = state.get("air_skill_spent", false)
	skill_hover = state.get("skill_hover", false)
	unstoppable = state["unstoppable"]
	perfect_dodge_awarded = state["perfect_dodge_awarded"]
	lift = state.get("lift", 0.0)
	lift_speed = state.get("lift_speed", 0.0)
	_apply_lift()
	_pending_strikes.assign((state["pending_strikes"] as Array).duplicate(true))
	health.current_health = state["health"]
	mana.current = state["mana"]
	state_machine.restore(state["state"])
	state_machine.current_state.load_state(state["state_data"])
	input_buffer.load_state(state["input_buffer"])
	double_tap.load_state(state["double_tap"])
	hitbox.load_state(state["hitbox"])
	hitbox.aim(facing)
	hurtbox.load_state(state["hurtbox"])


# --- Reações a componentes --------------------------------------------------

## Dois toques na mesma direção (só os lados): ligam a corrida e ficam
## anotados neste passo para o combo emendar o corte de lado.
func _on_double_tap(side: int) -> void:
	directional_tap = side
	if absi(side) == 1:
		_sprint_side = side


## A árvore mudou com o herói em cena (na santa): os bônus valem na hora.
func _on_tree_changed(hero_id: StringName) -> void:
	if hero_id != data.id or health.is_dead:
		return
	var missing := health.max_health - health.current_health
	stats = HeroStats.compute(data)
	_apply_data()
	health.current_health = maxi(health.max_health - missing, 1)


func _on_leveled_up(hero_id: StringName, level: int) -> void:
	if hero_id != data.id or health.is_dead:
		return
	feedback.leveled_up()
	leveled_up.emit(level)


func _on_hit_landed(_hurtbox: Hurtbox) -> void:
	if current_attack == null:
		return
	_confirm_swing(current_attack)
	_count_combo_hit(_hurtbox)
	feedback.hit_landed(current_attack.hitstop, current_attack.shake, current_attack.heavy, _hurtbox.get_parent())
	# A mana vem do peso do golpe, não do dano final: subir de nível ou dar
	# crítico não enche a barra mais rápido (só o Ganho de Mana faz isso).
	_gain_swing_mana(current_attack.damage)
	_heat_signature(current_attack)


func _on_strike_landed(_hurtbox: Hurtbox, area: StrikeArea, feeds_mana: bool) -> void:
	if feeds_mana and current_attack != null and current_attack.strikes.has(area.strike):
		_confirm_swing(current_attack)
	if area.strike.damage > 0:
		_count_combo_hit(_hurtbox)
	# Puxão que não move o alvo (pesado demais): quem é puxado é o herói.
	var move := area.strike.displace
	var struck := _hurtbox.get_parent() as Enemy if _hurtbox != null else null
	if move != null and move.kind == Displacement.Kind.PULL and struck != null:
		if not move.moves(struck.heft) and current_skill != null and pull_anchor == null:
			pull_anchor = struck
		feedback.pulled(struck, move.time if move.time > 0.0 else 0.6)
	feedback.hit_landed(area.strike.hitstop, area.strike.shake, area.strike.heavy, _hurtbox.get_parent())
	if feeds_mana:
		_gain_swing_mana(area.strike.damage)
		_heat_signature(current_attack)


## Soma um acerto no combo em curso ([member combo_meter]). O golpe é a
## habilidade em execução ou, fora dela, o golpe do momento.
func _count_combo_hit(struck: Hurtbox) -> void:
	var move := &""
	if current_skill != null:
		move = current_skill.id
	elif current_attack != null:
		move = current_attack.id
	combo_meter.hit(move, struck.get_parent() as Node2D if struck != null else null)


## O golpe em curso acertou: abre o cancelamento e, no ar, segura o herói no
## alto (ele para de cair e cai devagar junto com quem apanha).
func _confirm_swing(attack: AttackData) -> void:
	var first := not swing_connected
	swing_connected = true
	if first and not grounded and attack.hang > 0.0:
		velocity.y = minf(velocity.y, -attack.hang)
		gravity_scale = AIR_COMBO_GRAVITY


## Mana de um alvo acertado pelo golpe em curso: só os
## [constant MANA_TARGETS] primeiros alvos de cada golpe contam.
func _gain_swing_mana(weight: int) -> void:
	if _mana_hits >= MANA_TARGETS:
		return
	_mana_hits += 1
	_gain_mana(weight * mana_per_damage)


## Golpe do combo básico acertou: aquece a assinatura uma vez por golpe. O
## fecho (último do combo e os direcionais para cima e para baixo) vale mais.
func _heat_signature(attack: AttackData) -> void:
	if attack == null or _heated_swing or not is_basic_attack(attack):
		return
	_heated_swing = true
	var finisher: bool = (not combo.is_empty() and attack == combo.back()) or attack in [
		directionals.get(ClassData.UP), directionals.get(ClassData.DOWN), directionals.get(ClassData.DOWN_AIR)] \
		or attack in heavies.values()
	signature.heat(finisher, gains_mana)


func _on_hit_evaded(evaded: Hitbox) -> void:
	if perfect_dodge_awarded or state_machine.get_current_state_name() != &"Dodge":
		return
	perfect_dodge_awarded = true
	# Abre a janela do revide, virado para quem errou o golpe.
	riposte_left = RIPOSTE_WINDOW
	riposte_side = signf(evaded.global_position.x - global_position.x) if evaded != null else 0.0
	_gain_mana(perfect_dodge_mana)
	# Esquiva perfeita também atiça a assinatura (Aurélio: meia brasa).
	if signature.is_active():
		signature.bonus(signature.data.perfect_dodge_gain, gains_mana)
	feedback.perfect_dodge()
	perfect_dodge.emit()


## Um golpe valeu: guarda se ele derruba, para o dano que vem em seguida.
func _on_hit_received(source_hitbox: Hitbox) -> void:
	_knockdown_hit = source_hitbox.knockdown


## Modo Deus (teste): apanha normalmente (tranco, derrubada), mas a vida
## não desce e a mana não acaba.
## Invisível (teste): nenhum inimigo vê nem acerta. No servidor ele sai do
## grupo dos heróis (os inimigos procuram por ele) e o corpo fica
## invulnerável; no cliente só fica meio transparente, para saber que está ligado.
var unseen: bool = false


func set_unseen(on: bool, authority: bool = true) -> void:
	unseen = on
	modulate.a = 0.55 if on else 1.0
	if not authority:
		return
	hurtbox.set_invulnerable(&"unseen", on)
	if on:
		Scope.leave(self, &"hero")
	elif is_inside_tree():
		Scope.join(self, &"hero")


func set_god_mode(on: bool) -> void:
	health.undying = on
	mana.god = on
	moves_free = on
	if on and health.current_health < health.max_health:
		health.current_health = health.max_health
	mana.changed.emit(mana.current, mana.max_mana)


## Devolve a vida tirada pelo último golpe (a habilidade saiu por cima dele)
## e tira a mana que esse golpe tinha dado: o golpe desfeito não paga nada.
func undo_last_hit() -> void:
	if _last_hit_damage > 0 and not health.is_dead:
		health.heal(_last_hit_damage)
		mana.drain(_last_hit_mana)
	_last_hit_damage = 0
	_last_hit_mana = 0.0


func _on_damaged(amount: int, source: Node) -> void:
	_last_hit_damage = amount
	_last_hit_mana = 0.0
	_regen_wait = REGEN_PAUSE
	var knocks_down := _knockdown_hit or not grounded
	_knockdown_hit = false
	var knock_dir := Vector2.ZERO
	if source is Node2D:
		knock_dir = ((source as Node2D).global_position.direction_to(global_position))
	feedback.damaged(amount, knock_dir)
	if health.is_dead:
		return  # _on_died cuida do resto.
	var mana_before := mana.current
	_gain_mana(amount * mana_per_damage_taken)
	_last_hit_mana = mana.current - mana_before
	if unstoppable:
		grant_mercy(hurt_mercy)
		return
	# Enforcar (fase 2 do Carrasco): a corda é a mesma do laço, mas depois
	# de arrastado o herói é erguido por ele (ver [HangedState]).
	if source is Enemy and (source as Enemy).hangs():
		(source as Enemy).noose_caught(self)
	# Laço do Carrasco: em vez de empurrar, puxa para os pés dele.
	if source is Enemy and (source as Enemy).is_pulling():
		grant_mercy(hurt_mercy)
		var puller := source as Enemy
		var stop := puller.global_position.x + signf(global_position.x - puller.global_position.x) * puller.pull_stop()
		state_machine.transition_to(&"Hurt", {"knockback_dir": -knock_dir, "speed": puller.pull_speed, "stop_x": stop})
		return
	# Golpe no ar ou golpe que derruba: cai de costas e levanta, sem apanhar
	# nesse tempo (a piedade só conta depois de ficar de pé).
	if knocks_down:
		if is_zero_approx(knock_dir.x):
			knock_dir = -facing
		state_machine.transition_to(&"Knockdown", {"knockback_dir": knock_dir})
		return
	grant_mercy(hurt_mercy)
	state_machine.transition_to(&"Hurt", {"knockback_dir": knock_dir})


## O servidor disse que o herói morreu (cliente numa sala online).
func die_by_server() -> void:
	if state_machine.get_current_state_name() == &"Dead":
		return
	health.current_health = 0
	_on_died()


func _on_died() -> void:
	feedback.died()
	state_machine.transition_to(&"Dead")
	died.emit()
