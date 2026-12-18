shader_type canvas_item;
// Pinta um efeito pela cor do elemento (ver ElementPalette).
//
// O desenho do efeito vale só pelo BRILHO de cada pixel (o "cinza"): o
// brilho escolhe um degrau da rampa do elemento, sem misturar degraus, então
// o pixel continua nítido. O mesmo pixel faz as duas camadas do truque dos
// jogos de luta 2D, numa passada só (mistura pré-multiplicada):
//   1. por baixo, uma tinta escura que ESCURECE o fundo (lê de dia);
//   2. por cima, a cor da rampa, mais uma soma de luz que cresce com o
//      brilho (o miolo quente brilha de noite, a borda escura não).
// Pixel transparente colado no desenho vira contorno escuro de 1 px.
render_mode unshaded, blend_premul_alpha;

uniform sampler2D ramp : filter_nearest, repeat_disable;
uniform int steps = 7;
// Onde o brilho do desenho de origem passa de um degrau para o próximo
// (6 cortes = 7 degraus). Cada família de desenho tem os seus: ver
// ElementPalette.CUTS.
uniform float cuts[6];
// Sobe tantos degraus (fogo despertado: tudo mais quente).
uniform int shift = 0;
// Quanto a cor da rampa cobre o fundo (1 = tinta opaca, como antes).
uniform float body : hint_range(0.0, 1.0) = 0.95;
// Soma de luz no miolo (multiplica o brilho do degrau).
uniform float glow : hint_range(0.0, 2.0) = 0.25;
// Camada de trás: quanto escurece o fundo embaixo do efeito.
uniform float shade : hint_range(0.0, 1.0) = 0.6;
uniform vec3 shade_color : source_color = vec3(0.05, 0.01, 0.01);
// Contorno escuro em volta das formas desenhadas com textura.
uniform float rim : hint_range(0.0, 1.0) = 0.55;

// Cor do vértice (tinta e esmaecer de quem desenha): no fragmento o COLOR já
// vem multiplicado pela textura.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = COLOR;
	if (c.a <= 0.003) {
		float near = 0.0;
		if (rim > 0.0) {
			vec2 px = TEXTURE_PIXEL_SIZE;
			near = max(max(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
				max(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a));
		}
		if (near < 0.5) {
			discard;
		}
		float a = rim * tint.a;
		COLOR = vec4(shade_color * a, a);
	} else {
		float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
		float sat = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
		if (sat < 0.12 && lum < 0.6) {
			// Cinza e pardo (fumaça, fuligem, poeira) não são o
			// elemento: passam como são.
			COLOR = vec4(c.rgb * c.a, c.a);
		} else {
			int step = shift;
			for (int i = 0; i < 6; i++) {
				step += lum >= cuts[i] ? 1 : 0;
			}
			float index = float(clamp(step, 0, steps - 1));
			vec3 tone = texture(ramp, vec2((index + 0.5) / float(steps), 0.5)).rgb;
			float heat = index / float(steps - 1);
			float cover = 1.0 - (1.0 - shade) * (1.0 - body);
			vec3 rgb = shade_color * shade * (1.0 - body) + tone * (body + glow * heat * heat);
			COLOR = vec4(rgb * c.a, cover * c.a);
		}
	}
}
