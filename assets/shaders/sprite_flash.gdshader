shader_type canvas_item;
// Material dos sprites de ator (SheetVisual):
// - clarão de dano: mistura o sprite com uma cor chapada (branco por padrão);
// - luz contida: atores recebem só parte da luz das chamas, senão o herói
//   estoura de claro debaixo da própria lanterna.

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float light_gain : hint_range(0.0, 1.0) = 0.4;

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, flash_color.rgb, flash);
}

void light() {
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * light_gain, LIGHT_COLOR.a);
}
