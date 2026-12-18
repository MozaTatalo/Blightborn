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
// Para folhas de PIXEL ART desenhadas no estilo liso (lâmina acesa): borra
// o desenho em [soften] texels e lê o brilho pela luminância, não pelo canal
// mais forte (a folha já vem colorida, não em cinza).
uniform float soften = 0.0;
uniform bool luma = false;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = COLOR;
	if (soften > 0.0) {
		// Borrão 3x3 pré-multiplicado (o transparente não suja a cor).
		vec2 px = TEXTURE_PIXEL_SIZE * soften;
		vec4 acc = vec4(0.0);
		for (int i = -1; i <= 1; i++) {
			for (int j = -1; j <= 1; j++) {
				vec4 s = texture(TEXTURE, UV + vec2(float(i), float(j)) * px);
				float w = (i == 0 ? 2.0 : 1.0) * (j == 0 ? 2.0 : 1.0);
				acc += vec4(s.rgb * s.a, s.a) * w;
			}
		}
		acc /= 16.0;
		c = vec4(acc.a > 0.0 ? acc.rgb / acc.a : vec3(0.0), acc.a) * tint;
	}
	float bright = luma ? dot(c.rgb, vec3(0.30, 0.59, 0.11)) * 1.25 : max(c.r, max(c.g, c.b));
	float t = clamp(bright + lift, 0.0, 1.0);
	float u = (0.5 + t * float(steps - 1)) / float(steps);
	vec3 tone = texture(ramp, vec2(u, 0.5)).rgb;
	float a = c.a;
	// A camada de trás pega também o halo fraco (raiz): contorno escuro largo.
	// No miolo (alfa cheio) tapa o fundo todo: o céu não tinge o fogo.
	float behind = clamp(shade * sqrt(a) + (1.0 - shade) * a * a, 0.0, 1.0);
	COLOR = vec4(tone * a * gain * (0.35 + 0.65 * t), behind);
}
