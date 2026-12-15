shader_type canvas_item;
// Material dos sprites de ator (SheetVisual):
// - clarão de dano: mistura o sprite com uma cor chapada (branco por padrão);
// - luz contida: atores recebem só parte da luz das chamas, senão o herói
//   estoura de claro debaixo da própria lanterna;
// - contorno de luz: a beira do desenho virada para uma chama acende na cor
//   dela (1 a 2 px), como se o fogo recortasse o ator do escuro.

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float light_gain : hint_range(0.0, 1.0) = 0.4;
// Força do contorno de luz (0 = sem contorno).
uniform float rim_gain : hint_range(0.0, 8.0) = 0.0;
// -1 quando o quadro está espelhado (o lado da luz troca na textura).
uniform float facing = 1.0;

// Quanto cada lado do pixel dá para o vazio (direita, esquerda, baixo, cima
// na textura): calculado no fragmento e lido na luz.
varying vec4 open_sides;

float _open(sampler2D tex, vec2 uv, vec2 step_uv) {
	return 1.0 - texture(tex, uv + step_uv).a;
}

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, flash_color.rgb, flash);
	vec2 px = TEXTURE_PIXEL_SIZE;
	open_sides = vec4(
		_open(TEXTURE, UV, vec2(px.x, 0.0)), _open(TEXTURE, UV, vec2(-px.x, 0.0)),
		_open(TEXTURE, UV, vec2(0.0, px.y)), _open(TEXTURE, UV, vec2(0.0, -px.y)));
}

void light() {
	vec3 lit = LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * light_gain;
	// Beira virada para a luz: o vizinho na direção dela é transparente.
	vec2 toward = LIGHT_DIRECTION.xy;
	toward.x *= facing;
	float rim = max(
		(toward.x > 0.0 ? open_sides.x : open_sides.y) * step(0.35, abs(toward.x)),
		(toward.y > 0.0 ? open_sides.z : open_sides.w) * step(0.35, abs(toward.y))) * COLOR.a;
	lit += LIGHT_COLOR.rgb * (COLOR.rgb * 0.6 + 0.3) * LIGHT_ENERGY * rim * rim_gain;
	LIGHT = vec4(lit, LIGHT_COLOR.a);
}
