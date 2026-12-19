class_name HeroFeedback
extends RefCounted
## Tudo que o herói faz de som, partícula, tremor e pausa de impacto.
##
## O herói e os estados só avisam o que aconteceu ("pulou", "acertou");
## como isso soa e aparece fica aqui. Duas razões:
## - quando o cliente refaz passos depois de uma correção da rede
##   ([member muted]), nada toca de novo;
## - o herói dos outros jogadores, que não roda a lógica, pode disparar
##   os mesmos efeitos a partir do que o servidor manda.

## Parada da suprema (s reais): o cenário apaga, todo mundo congela no
## desenho e o clarão abre na lâmina antes de o golpe começar. Cabe dentro
## da carga da suprema, então não alonga nem atrasa o golpe.
const ULTIMATE_PAUSE := 0.42
## Tranco de zoom durante a parada.
const ULTIMATE_PUNCH := 1.3
## Onde nasce o clarão da parada, a partir do peito (x para a frente).
const ULTIMATE_STAR := Vector2(20.0, -22.0)
## O gancho do Contrafogo pode pegar vários de uma vez: o tranco soa uma vez.
const YANK_SOUND_GAP_MS := 250

## Calado: a lógica roda, mas nenhum efeito sai.
var muted: bool = false

var _hero: Hero
var _ember_ready: bool = false
var _ember_sound_at: int = -100000
var _yank_sound_at: int = -100000


func _init(hero: Hero) -> void:
	_hero = hero


func mana_denied() -> void:
	if muted:
		return
	Sfx.play(&"ui_deny", -6.0)


func jumped() -> void:
	if muted:
		return
	Sfx.play(&"jump", -10.0)
	Vfx.dust(_hero.global_position, 3)


func landed() -> void:
	if muted:
		return
	Vfx.dust(_hero.global_position, 3)
	Sfx.play(&"land", -9.0)


## Mergulho do ar bateu no chão: impacto (poeira, faísca e um tranco curto).
func dive_landed() -> void:
	if muted:
		return
	GameFeel.shake(0.45)
	# Sem som de lâmina no chão (Italo, 2026-12-08): só a queda pesada.
	Sfx.play(&"land", -3.0, 0.85)
	Vfx.dust(_hero.global_position + _hero.facing * 10.0, 7)
	Vfx.sparks(_hero.global_position + _hero.facing * 12.0, Vector2.UP, 6)


func stepped(sprinting: bool) -> void:
	if muted:
		return
	Sfx.play(Sfx.footstep(), -11.0 if sprinting else -14.0)
	Vfx.dust(_hero.global_position, 4 if sprinting else 2)


func sprint_started() -> void:
	if muted:
		return
	Vfx.dust(_hero.global_position, 5)


func dodged() -> void:
	if muted:
		return
	# Esquiva bem sutil: só um farfalhar de capa, baixinho (pedido do Italo).
	Sfx.play(&"dodge_soft" if Sfx.has_sound(&"dodge_soft") else &"dodge", -15.0)
	Vfx.dust(_hero.global_position, 5)


func perfect_dodge() -> void:
	if muted:
		return
	GameFeel.hitstop(0.07)
	# Sem som próprio (Italo, 2026-12-09): o da esquiva já basta.
	Vfx.ring(_hero.global_position, Color(0.75, 0.9, 1.0), 26.0)
	if _hero.signature.is_active():
		# A esquiva atiçou a assinatura: faísca de brasa no corpo.
		Vfx.sparks(_hero.global_position + SideView.CHEST, Vector2.UP, 8)
		Vfx.embers(_hero.global_position + SideView.CHEST, 6, _element())


func swung(heavy: bool) -> void:
	if muted:
		return
	Sfx.play(&"swing_heavy" if heavy else &"swing", -5.0)


func bolt_fired() -> void:
	if muted:
		return
	Sfx.play(&"bolt", -5.0)


## Um golpe do herói acertou [param target]: o som é o do material dele
## (carne, osso, armadura, palha; ver [method EnemySounds.hit_sound]).
func hit_landed(hitstop: float, shake: float, heavy: bool, target: Node = null) -> void:
	if muted:
		return
	GameFeel.hitstop(hitstop)
	GameFeel.shake(shake)
	var hit := EnemySounds.hit_sound(target)
	Sfx.play(hit[0], hit[1])
	if hit.size() > 2:
		Sfx.play(hit[2], hit[3])  # carne por baixo do osso/armadura
	if heavy:
		Sfx.play(&"hit_heavy", -6.0)


func skill_cast(skill: SkillData) -> void:
	if muted:
		return
	if skill.is_ultimate():
		_ultimate_pause()
	# Som nenhum aqui: cada efeito da habilidade toca o seu na hora em que
	# aparece (ver SkillSounds), sincronizado com o golpe.
	var fiery := _fiery(skill)
	var element := _element() if fiery else &""
	Vfx.cast(_hero.global_position, PyreFx.FLAME if fiery else _hero.hero_class.trail_color, skill.tier, element)
	if skill.ablaze:
		Vfx.embers(_hero.global_position + SideView.CHEST, 8, element)
	if skill.dim > 0.0:
		Vfx.dim(_hero, skill.dim, skill.total_duration())
	if skill.zoom != 1.0:
		GameFeel.focus(skill.zoom, skill.total_duration())


## A habilidade é de fogo: a lâmina acende nela ou alguma batida carrega fogo
## (a Pira da Vila). Sem isso a concentração dela saía sem a cor do elemento,
## em riscos cinza.
func _fiery(skill: SkillData) -> bool:
	if skill.ablaze:
		return true
	for beat: AttackData in skill.beats:
		if beat.charge == &"fire" or beat.charge == &"embers":
			return true
	return false


## A parada da suprema. O clarão todo mundo vê; apagar a tela, congelar os
## desenhos e o tranco de zoom só para quem soltou (numa sala cheia, a
## suprema dos outros não pode parar a minha tela).
func _ultimate_pause() -> void:
	# O clarão nasce na lâmina erguida, à frente e acima do peito, para não
	# tampar o corpo dele (a pose de carga não tem lâmina medida).
	var side := -1.0 if _hero.facing.x < 0.0 else 1.0
	var at := _hero.global_position + SideView.CHEST + Vector2(ULTIMATE_STAR.x * side, ULTIMATE_STAR.y)
	var mine := _hero.local_control
	Vfx.superpause(_hero, at, ULTIMATE_PAUSE, _element(), mine)
	# O Italo escolheu os dois sons da parada: o ar sendo puxado por baixo e
	# o clarão por cima.
	Sfx.play(&"super_inhale", -7.0)
	Sfx.play(&"super_flash", -4.0)
	if mine:
		GameFeel.superpause(ULTIMATE_PAUSE, _hero)
		GameFeel.punch(ULTIMATE_PUNCH, ULTIMATE_PAUSE)


## Emendar: o herói se desfez em cinza em [param from] e reapareceu em [param to].
func vanished(from: Vector2, to: Vector2) -> void:
	if muted:
		return
	var element := _element()
	# Onde ele estava: o vulto se desfaz em cinza e o sopro sobe.
	var visual := _hero.get_node_or_null(^"Visual")
	if visual != null and visual.has_method(&"ghost_frame"):
		Vfx.ash_ghost(from, visual.call(&"ghost_frame"), element)
	Vfx.ash_puff(from + SideView.CHEST)
	Vfx.ash(from + SideView.CHEST, 14, Vector2(10.0, 22.0), 0.0, true, element)
	Vfx.embers(from + SideView.CHEST, 6, element)
	# Onde ele chega: cinza abrindo e brasas.
	Vfx.ash_puff(to + SideView.CHEST, 0.8)
	Vfx.embers(to + SideView.CHEST, 8, element)
	Sfx.play(&"ash_vanish", -6.0)


## Abrir: o puxão do Contrafogo pegou [param target] (até [param time] s).
func pulled(target: Node2D, time: float) -> void:
	if muted:
		return
	Vfx.backdraft(_hero, target, time, _element())
	_yank_sound()


## O tranco do gancho: uma vez por lançamento, mesmo que ele pegue vários.
func _yank_sound() -> void:
	var now := Time.get_ticks_msec()
	if now - _yank_sound_at < YANK_SOUND_GAP_MS:
		return
	_yank_sound_at = now
	Sfx.play(&"chain_yank", -3.0)


## Uma batida de habilidade começou a carregar.
func beat_charged(beat: AttackData) -> void:
	if muted:
		return
	match beat.charge:
		&"blade":
			Vfx.charge(_hero.global_position, _hero.hero_class.trail_color, beat.windup)
		&"fire":
			Vfx.charge(_hero.global_position, PyreFx.FLAME, beat.windup, 70.0, _element())
		&"embers":
			# F despertado: fagulhas douradas (sem labareda no corpo) e as três
			# brasas voltando para a lâmina.
			Vfx.charge(_hero.global_position, PyreFx.GOLD_FLAME, beat.windup, 70.0, _element(), true)
			Vfx.ember_orbit(_hero.global_position, -1.0 if _hero.facing.x < 0.0 else 1.0, beat.windup, _element())


func damaged(amount: int, knock_dir: Vector2) -> void:
	if muted:
		return
	GameFeel.hitstop(0.1)
	GameFeel.shake(0.55)
	Sfx.play(&"hurt_impact", -2.0)
	Vfx.blood(_hero.global_position + Vector2(0, -12), knock_dir, 10)
	Vfx.damage_number(_hero.global_position, amount, Color(0.95, 0.25, 0.2), true)


## Enforcado: um corte na corda acima da cabeça.
func noose_cut() -> void:
	if muted:
		return
	var side := -1.0 if _hero.facing.x < 0.0 else 1.0
	Vfx.rope_snap(_hero.drawn_position() + Vector2(0.0, -HangedState.NECK_HEIGHT - HangedState.ROPE_STUB - 2.0), side)


## Derrubado: o corpo bateu de costas no chão.
func knocked_down() -> void:
	if muted:
		return
	GameFeel.shake(0.35)
	Sfx.play(&"knockdown", -6.0)
	Vfx.dust(_hero.global_position, 7)


func died() -> void:
	if muted:
		return
	GameFeel.hitstop(0.35)
	GameFeel.shake(1.0)
	Sfx.play(&"hero_death")
	Vfx.stain(_hero.global_position, 9.0)


func leveled_up() -> void:
	if muted:
		return
	Sfx.play(&"level_up", -4.0)
	Vfx.ring(_hero.global_position + Vector2(0, -14), _hero.data.glow_color, 40.0)
	Vfx.embers(_hero.global_position + Vector2(0, -14), 14)


## A brasa da vez encheu: estalo de fogo (no máximo um a cada meio segundo,
## para a correção da rede não repetir o som).
func signature_changed(ready: bool) -> void:
	var was := _ember_ready
	_ember_ready = ready
	if muted or not ready or was:
		return
	var now := Time.get_ticks_msec()
	if now - _ember_sound_at < 500:
		return
	_ember_sound_at = now
	Sfx.play(&"ember_ready", 0.0)


## Elemento do herói (pinta os efeitos dele; ver [ElementPalette]).
func _element() -> StringName:
	return _hero.data.element if _hero.data != null else &""


## Mais um degrau da escada de mão.
func climbed_rung() -> void:
	if muted:
		return
	Sfx.play(&"climb", -14.0)


## Levantou depois de derrubado.
func got_up() -> void:
	if muted:
		return
	Sfx.play(&"getup_dark", -7.0)
