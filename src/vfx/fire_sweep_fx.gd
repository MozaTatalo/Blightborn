class_name FireSweepFx
extends SkillFx
## IV · Pira da Vila (final), liso: uma parede de fogo que VARRE a tela de
## trás do herói para a frente, como uma onda, e deixa tudo em brasa atrás
## dela. No F despertado ([member bounce]) ela volta pelo mesmo caminho.
##
## Cada coluna acende quando a crista passa: sobe alta, baixa para uma chama
## de chão que arde um tempo e apaga. Desenho das chamas: [FlameSheets] (a
## folha estica até a altura pedida). Fica atrás dos atores (Vfx põe).

## Segundos para a crista atravessar de uma ponta à outra.
var travel: float = 0.55
## Quanto a chama de chão arde depois que a crista passa.
var linger: float = 1.0
## Altura da crista (px).
var crest: float = 118.0
## Volta pelo mesmo caminho logo depois (F despertado).
var bounce: bool = false
## Fogo branco-dourado (F despertado).
var gold: bool = false

const STEP := 11.0
const FPS := 12.0
const BACK_TINT := Color(0.72, 0.4, 0.34)


func _init() -> void:
	light_energy = 2.0
	light_color = PyreFx.FLAME


func _ready() -> void:
	use_smooth()
	if gold:
		hot = true
		light_color = PyreFx.GOLD_CORE
	duration = travel * (2.0 if bounce else 1.0) + (0.15 if bounce else 0.0) + linger + 0.3
	super()
	opaque()


## Altura da chama da coluna em [param x] agora (as duas passadas somadas).
func _height(x: float) -> float:
	var span := maxf(radius * 2.0, 1.0)
	var go := _pass(_time - travel * (x + radius) / span)
	if not bounce:
		return go
	var back_start := travel + 0.15
	return maxf(go * 0.7, _pass(_time - back_start - travel * (radius - x) / span))


func _pass(age: float) -> float:
	if age <= 0.0:
		return 0.0
	var rise := ease_out(age / 0.09)
	var settle := lerpf(crest, crest * 0.3, clampf((age - 0.09) / 0.3, 0.0, 1.0))
	var die := 1.0 - pow(clampf((age - 0.3) / linger, 0.0, 1.0), 1.4)
	return settle * rise * die


func _paint(_t: float) -> void:
	for back: bool in [true, false]:
		var x := -radius + (STEP * 0.5 if back else 0.0)
		var index := 100 if back else 0
		while x <= radius:
			var height := _height(x) * (1.12 if back else 1.0) * (0.85 + 0.3 * noise(index + 7))
			var tier := _tier(height)
			if tier >= 0:
				var frame := int(_time * FPS + noise(index) * FlameSheets.FRAMES) % FlameSheets.FRAMES
				FlameSheets.draw(self, tier, Vector2(x, 0.0), frame, noise(index + 5) > 0.5,
					BACK_TINT if back else Color.WHITE, smooth, gold, height if smooth else 0.0)
			x += STEP
			index += 1
	# Fagulhas soltas acima da crista.
	for index: int in 28:
		var born := noise(index + 400) * (duration - 0.6)
		var life := (_time - born) / 0.6
		if life <= 0.0 or life >= 1.0:
			continue
		var x := (noise(index + 410) * 2.0 - 1.0) * radius
		if _height(x) < 8.0:
			continue
		var spot := Vector2(x + sin(life * 5.0 + index) * 4.0, -_height(x) * 0.8 - 40.0 * life)
		var heat := lerpf(1.0, 0.35, life)
		FlameSheets.streak(self, spot, spot + Vector2(0.0, 5.0), 2.2, Color(heat, heat, heat, 1.0 - life * 0.6))


func _tier(height: float) -> int:
	var tier := -1
	for index: int in PyreFx.TIER_FROM.size():
		if height >= PyreFx.TIER_FROM[index]:
			tier = index
	return tier
