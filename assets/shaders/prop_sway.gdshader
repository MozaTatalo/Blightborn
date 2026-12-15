shader_type canvas_item;
// Balanço de peça pendurada (gaiola na corrente, enforcado, flâmula, roupa
// no varal): um trecho do desenho pende de cima e vai e volta com o vento.
// Linha a linha, em pixels inteiros: não borra nem entorta o traço.

// A peça dentro do atlas (x, y, largura, altura em px da textura).
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);
// O trecho que balança, em px da peça; o alto dele é onde está preso.
uniform vec4 sway_rect = vec4(0.0, 0.0, 1.0, 1.0);
// Quanto a ponta de baixo anda para cada lado (px), ritmo e defasagem.
uniform float reach = 2.0;
uniform float pace = 1.0;
uniform float phase = 0.0;

// A cor da peça (modulate), sem a textura.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 pixel = floor(UV / TEXTURE_PIXEL_SIZE - region.xy);
	float down = clamp((pixel.y - sway_rect.y) / sway_rect.w, 0.0, 1.0);
	float wind = sin(TIME * pace + phase) * 0.75 + sin(TIME * pace * 2.3 + phase * 1.7) * 0.25;
	float shift = round(reach * down * wind);
	float source = pixel.x - shift;
	bool hangs = pixel.y >= sway_rect.y && pixel.y < sway_rect.y + sway_rect.w;
	bool from_inside = source >= sway_rect.x && source < sway_rect.x + sway_rect.z;
	bool inside = pixel.x >= sway_rect.x && pixel.x < sway_rect.x + sway_rect.z;
	vec4 still = texture(TEXTURE, UV);
	if (hangs && inside) {
		// O lugar de onde o trecho saiu fica vazio.
		still = vec4(0.0);
	}
	vec4 moved = vec4(0.0);
	if (hangs && from_inside) {
		moved = texture(TEXTURE, (vec2(source, pixel.y) + region.xy + 0.5) * TEXTURE_PIXEL_SIZE);
	}
	COLOR = tint * mix(still, moved, step(0.5, moved.a));
}
