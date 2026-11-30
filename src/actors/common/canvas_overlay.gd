class_name CanvasOverlay
extends Node2D
## Camada de desenho emprestada: quem a cria passa um [member painter] e ele é
## chamado no [method _draw] deste nó. Serve para desenhar por cima de um
## sprite irmão sem criar um script para cada caso.

## Função que recebe este nó e desenha nele (draw_line, draw_arc...).
var painter: Callable


func _draw() -> void:
	if painter.is_valid():
		painter.call(self)
