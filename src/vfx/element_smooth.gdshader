shader_type canvas_item;
// Pinta um efeito LISO (alta resolução, desenho em cinza) pela cor do
// elemento, como os efeitos dos jogos de luta 2D (ver ElementPalette e
// tools/art/gen_smooth_fx.py). O cinza escolhe o ponto da rampa (sem
// degraus: liso). Numa passada só (mistura pré-multiplicada):
//   1. a camada de trás ESCURECE o fundo onde o efeito passa (lê de dia);
//   2. a cor da rampa é SOMADA por cima (brilha de noite, miolo branco).
render_mode unshaded, blend_premul_alpha;

uniform sampler2D ramp : filter_linear, repeat_disable;
uniform int steps = 7;
// Sobe o brilho (fogo despertado).
uniform float lift = 0.0;
// Quanto a camada de trás escurece o fundo.
uniform float shade : hint_range(0.0, 1.0) = 0.75;
// Força da soma de luz.
uniform float gain : hint_range(0.0, 3.0) = 1.3;

void fragment() {
	vec4 c = COLOR;
	float t = clamp(max(c.r, max(c.g, c.b)) + lift, 0.0, 1.0);
	float u = (0.5 + t * float(steps - 1)) / float(steps);
	vec3 tone = texture(ramp, vec2(u, 0.5)).rgb;
	float a = c.a;
	// A camada de trás pega também o halo fraco (raiz): contorno escuro largo.
	COLOR = vec4(tone * a * gain * (0.35 + 0.65 * t), shade * sqrt(a));
}
