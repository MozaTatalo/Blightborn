class_name QuakeFx
extends SkillFx
## Tremor: lascas de pedra saltam do chão em fila, do ponto do impacto para
## fora, e voltam a afundar. [member both_sides] abre para os dois lados
## (pancada em volta); senão só para a frente (corte que racha o chão).

const STONE := Color(0.20, 0.18, 0.17)
const STEP := 9.0

var both_sides: bool = true


func _init() -> void:
	duration = 0.5
	light_energy = 0.9


func _ready() -> void:
	super()
	# Pedra não brilha: só a borda quente usa a cor da classe.
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat


func _paint(t: float) -> void:
	var count := maxi(int(radius / STEP), 2)
	for index: int in count:
		var reach := float(index + 1) / count
		# A onda corre: lasca mais longe nasce mais tarde.
		var local := (t - reach * 0.35) / 0.65
		if local <= 0.0 or local >= 1.0:
			continue
		var rise := sin(PI * minf(local * 1.6, 1.0)) if local < 0.625 else 1.0 - (local - 0.625) / 0.375
		var height := (8.0 + 14.0 * noise(index) + (6.0 if heavy else 0.0)) * rise * (1.0 - 0.35 * reach)
		var x := distance + (index + 1) * STEP
		_shard(x, height, 0.5 * noise(index + 9) - 0.1, 1.0 - local)
		if both_sides:
			_shard(distance - (index + 1) * STEP, height * (0.8 + 0.4 * noise(index + 30)), 0.1 - 0.5 * noise(index + 50), 1.0 - local)
	# Clarão rente ao chão no ponto do impacto.
	var glow := 1.0 - ease_out(t / 0.35)
	if glow > 0.0:
		var half := radius * (0.3 + 0.7 * ease_out(t / 0.35))
		var from := distance - (half if both_sides else 4.0)
		draw_rect(Rect2(from, -2.0, half + (half if both_sides else 4.0), 2.0), Color(color, 0.8 * glow))
		draw_rect(Rect2(from, -1.0, half + (half if both_sides else 4.0), 1.0), Color(1, 1, 1, glow))


## Lasca triangular fincada em [param x], inclinada por [param lean].
func _shard(x: float, height: float, lean: float, life: float) -> void:
	if height < 1.5:
		return
	var tip := Vector2(x + lean * height, -height)
	var half := 2.0 + height * 0.16
	tri(Vector2(x - half, 0), tip, Vector2(x + half, 0), Color(STONE, 1.0))
	tri(Vector2(x - half, 0), tip, Vector2(x - half * 0.3, 0), Color(STONE.lightened(0.18), 1.0))
	draw_line(Vector2(x - half, 0), tip, Color(color, 0.7 * life), 1.0)
