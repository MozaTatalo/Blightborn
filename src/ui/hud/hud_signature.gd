class_name HudSignature
extends RefCounted
## Desenha na HUD o recurso próprio do herói ([SignatureGauge]): uma brasa
## (losango) por carga, em três estados: queimada (acesa, branco-dourada:
## aquela já está em uso), a que está enchendo (de baixo para cima; cheia,
## pulsa pronta para queimar) e vazia (ainda não começou: as casas enchem uma
## de cada vez). Ao lado, o bônus com o tempo que resta sem acertar, e o aviso
## quando a habilidade despertada está pronta. Quem chama é a [HudBars].

const SIZE := 10.0
const GAP := 4.0
const EMPTY := Color(0.10, 0.07, 0.06, 0.9)
const RIM := Color(0.02, 0.01, 0.01, 1.0)
const ASH := Color(0.35, 0.22, 0.16)
## Casa queimada (em uso): branco-dourado, a cor do fogo do F despertado.
const LIT := Color(1.0, 0.93, 0.62)
const LIT_CORE := Color(1.0, 1.0, 0.92)


## Desenha a partir de [param at] (canto de cima à esquerda). Não faz nada se
## o herói não tem assinatura.
static func draw(canvas: CanvasItem, at: Vector2, gauge: SignatureGauge, font: Font, slot_key: String) -> void:
	if gauge == null or not gauge.is_active():
		return
	var color := gauge.data.color
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 120.0)
	for index: int in gauge.max_charge():
		var center := at + Vector2(SIZE * 0.5 + index * (SIZE + GAP), SIZE * 0.5)
		_diamond(canvas, center, SIZE * 0.5 + 1.0, RIM)
		_diamond(canvas, center, SIZE * 0.5, EMPTY)
		if index < gauge.burned:
			# Queimada: acesa em branco-dourado, com miolo claro.
			_diamond(canvas, center, SIZE * 0.5, LIT.lerp(LIT_CORE, 0.25 * pulse))
			_diamond(canvas, center, SIZE * 0.5 - 3.0, LIT_CORE)
			continue
		var fill := clampf(gauge.charge, 0.0, 1.0) if index == gauge.burned else 0.0
		if fill > 0.0:
			var tint := color if fill >= 1.0 else color.lerp(ASH, 0.45)
			if fill >= 1.0:
				tint = tint.lerp(Color(1.0, 0.9, 0.6), 0.35 * pulse)
			_diamond_fill(canvas, center, SIZE * 0.5 - 1.0, fill, tint)
		if index == gauge.burned and gauge.flash_left > 0.0:
			# Brilho rápido: a esquiva perfeita atiçou esta casa.
			var flare := gauge.flash_left / SignatureGauge.FLASH_TIME
			_diamond(canvas, center, SIZE * 0.5 + 1.0 + 3.0 * flare, Color(LIT_CORE, 0.55 * flare))
			_diamond_fill(canvas, center, SIZE * 0.5 - 1.0, clampf(gauge.charge, 0.0, 1.0), Color(LIT_CORE, 0.8 * flare))
	var text_at := at + Vector2(gauge.max_charge() * (SIZE + GAP) + 4.0, SIZE - 1.0)
	if gauge.burned > 0:
		var bonus := "+%d%%" % roundi(gauge.burned * gauge.data.burn_bonus * 100.0)
		if gauge.awakens(gauge.data.awakened_slot):
			bonus += "  %s DESPERTO" % slot_key
		var glow := color.lerp(Color.WHITE, 0.3 * pulse)
		canvas.draw_string(font, text_at + Vector2.ONE, bonus, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0, 0, 0, 0.8))
		canvas.draw_string(font, text_at, bonus, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, glow)
		# Fio com o tempo que o bônus ainda dura.
		var width := gauge.max_charge() * (SIZE + GAP) - GAP
		var ratio := clampf(gauge.burn_left / gauge.data.burn_time, 0.0, 1.0)
		var bar := Rect2(at + Vector2(0.0, SIZE + 3.0), Vector2(width, 2.0))
		canvas.draw_rect(bar, EMPTY)
		canvas.draw_rect(Rect2(bar.position, Vector2(width * ratio, 2.0)), color)


static func _diamond(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, -radius), center + Vector2(radius, 0),
		center + Vector2(0, radius), center + Vector2(-radius, 0),
	]), color)


## Losango cheio só até [param fill] (0 a 1), de baixo para cima.
static func _diamond_fill(canvas: CanvasItem, center: Vector2, radius: float, fill: float, color: Color) -> void:
	var top := center.y + radius - 2.0 * radius * fill
	var points := PackedVector2Array()
	var corners := [center + Vector2(0, -radius), center + Vector2(radius, 0),
		center + Vector2(0, radius), center + Vector2(-radius, 0)]
	for index: int in corners.size():
		var a: Vector2 = corners[index]
		var b: Vector2 = corners[(index + 1) % corners.size()]
		if a.y >= top:
			points.append(a)
		if (a.y < top) != (b.y < top):
			var t := (top - a.y) / (b.y - a.y)
			points.append(a.lerp(b, t))
	if points.size() >= 3:
		canvas.draw_colored_polygon(points, color)
