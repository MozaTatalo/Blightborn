class_name Level
extends RefCounted
## A sala do protótipo: chão e plataformas. Igual no servidor e no cliente.

const WIDTH := 960.0
const FLOOR := 300.0
const WALL := 8.0
## Plataformas de mão única: [x inicial, x final, altura do topo].
const PLATFORMS: Array[Vector3] = [
	Vector3(150, 330, 246),
	Vector3(380, 560, 200),
	Vector3(620, 800, 246),
	Vector3(820, 940, 190),
]


## Topo mais alto em que um corpo pousa ao descer de [param from_y] até
## [param to_y] na coluna [param x]. INF se não pousa em nada.
static func landing(x: float, from_y: float, to_y: float) -> float:
	var best := INF
	if to_y >= FLOOR:
		best = FLOOR
	for platform: Vector3 in PLATFORMS:
		if x < platform.x or x > platform.y:
			continue
		if from_y <= platform.z + 0.01 and to_y >= platform.z and platform.z < best:
			best = platform.z
	return best
