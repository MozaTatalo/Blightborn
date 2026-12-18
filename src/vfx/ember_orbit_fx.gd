class_name EmberOrbitFx
extends SkillFx
## As três brasas queimadas voltam: três losangos de brasa (os mesmos da HUD)
## giram em volta do peito do Aurélio enquanto ele ergue a espada e, no fim
## da carga, voam para a ponta da lâmina e estouram num clarão branco.
## Marca de que o F que vem é o despertado, não a Pira comum.

## Ponta da espada erguida (quadro 4 de skill_charge), a partir dos pés.
const TIP := Vector2(20.0, -60.0)
const COUNT := 3
const FPS := 15.0
const OUTLINE := Color(0.22, 0.05, 0.03)
const HOT := Color(1.0, 0.62, 0.18)
const CORE := Color(1.0, 0.95, 0.70)
## Fração da carga em que elas largam o giro e vão para a lâmina.
const GATHER := 0.7


func _init() -> void:
	light_energy = 1.2
	light_color = HOT


func _ready() -> void:
	use_smooth()
	super()
	opaque()


func _paint(_t: float) -> void:
	if smooth:
		_paint_smooth(clampf(_time / duration, 0.0, 1.0))
		return
	# Passo de quadro, como animação desenhada.
	var t := floorf(_time * FPS) / FPS / duration
	for index: int in COUNT:
		var spin := t * TAU * 1.6 + index * TAU / COUNT
		var orbit := SideView.CHEST + Vector2(cos(spin) * 30.0, sin(spin) * 12.0)
		var pull := clampf((t - GATHER) / (1.0 - GATHER - 0.08), 0.0, 1.0)
		var at := orbit.lerp(TIP, pull * pull).round()
		if pull < 1.0:
			_pip(at, 4 if pull < 0.6 else 3)
	var flash := clampf((t - 0.92) / 0.08, 0.0, 1.0)
	if flash > 0.0:
		var size := roundf(3.0 + 7.0 * flash)
		draw_rect(Rect2(TIP - Vector2(size, 1), Vector2(size * 2.0 + 1.0, 3)), CORE)
		draw_rect(Rect2(TIP - Vector2(1, size), Vector2(3, size * 2.0 + 1.0)), CORE)


## Losango de pixel com contorno escuro e miolo claro.
func _pip(at: Vector2, size: int) -> void:
	for row: int in range(-size - 1, size + 2):
		var half := size + 1 - absi(row)
		draw_rect(Rect2(at.x - half, at.y + row, half * 2 + 1, 1), OUTLINE)
	for row: int in range(-size, size + 1):
		var half := size - absi(row)
		draw_rect(Rect2(at.x - half, at.y + row, half * 2 + 1, 1), HOT)
	draw_rect(Rect2(at.x - 1, at.y - 1, 2, 2), CORE)


## Estilo liso (ver [ElementPalette]): três brasas de luz fofa com rastro
## que giram, voam para a ponta da lâmina e estouram numa estrela.
func _paint_smooth(t: float) -> void:
	for index: int in COUNT:
		var pull := clampf((t - GATHER) / (1.0 - GATHER - 0.08), 0.0, 1.0)
		if pull >= 1.0:
			continue
		var at := _orbit(t, index).lerp(TIP, pull * pull)
		var before := _orbit(maxf(t - 0.06, 0.0), index).lerp(TIP, pow(clampf((t - 0.06 - GATHER) / (1.0 - GATHER - 0.08), 0.0, 1.0), 2.0))
		FlameSheets.streak(self, before, at, 4.0, Color(0.5, 0.5, 0.5, 0.8))
		FlameSheets.dot(self, at, 6.0, Color(0.6, 0.6, 0.6, 0.8))
		FlameSheets.dot(self, at, 3.0, Color(1, 1, 1))
	var flash := clampf((t - 0.92) / 0.08, 0.0, 1.0)
	if flash > 0.0:
		var size := 4.0 + 12.0 * flash
		FlameSheets.dot(self, TIP, size, Color(0.8, 0.8, 0.8, 1.0 - flash * 0.5))
		FlameSheets.streak(self, TIP - Vector2(size * 1.4, 0), TIP + Vector2(size * 1.4, 0), 2.4, Color(1, 1, 1))
		FlameSheets.streak(self, TIP - Vector2(0, size * 1.4), TIP + Vector2(0, size * 1.4), 2.4, Color(1, 1, 1))


func _orbit(t: float, index: int) -> Vector2:
	var spin := t * TAU * 1.6 + index * TAU / COUNT
	return SideView.CHEST + Vector2(cos(spin) * 30.0, sin(spin) * 12.0)
