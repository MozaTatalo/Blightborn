extends Node
## Sonda de teste da rede: de segundo em segundo imprime o estado do
## cliente (conexão, correções, quem mais está na sala). Entra na cena só
## quando o jogo é aberto com [code]-- --net-probe=SEGUNDOS[/code].

var _left: float = 0.0
var _next: float = 2.0
var _elapsed: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_left = 12.0


func setup(seconds: float) -> void:
	_left = seconds


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _next:
		_next += 2.0
		var hero := get_tree().get_first_node_in_group(&"hero") as Node2D
		print("SONDA t=%.0f status=%d id=%d correcoes=%d outros=%d heroi=%s" % [
			_elapsed, Net.status, Net.my_id, Net.corrections, Net.others_in_room(),
			hero.global_position.round() if hero else Vector2.ZERO,
		])
	if _elapsed >= _left:
		get_tree().quit()
