shader_type canvas_item;
// S · Passo de Cinza: o vulto do herói que fica para trás e se desfaz em
// cinza. Desenha a silhueta do quadro em cinza, com a borda do que está
// sumindo em brasa, e some em grãos (do alto para baixo, subindo um pouco).
render_mode unshaded;

// 0 = inteiro, 1 = sumiu.
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 ash : source_color = vec4(0.50, 0.48, 0.46, 1.0);
uniform vec4 ember : source_color = vec4(1.0, 0.50, 0.14, 1.0);
// Tamanho do grão, em texels do sprite.
uniform float grain = 2.0;
// Retângulo do quadro na folha (UV), para o grão não depender da folha.
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 local = (UV - region.xy) / region.zw;
	// O que já virou cinza sobe e se espalha.
	vec2 drift = vec2(0.0, progress * progress * 0.10);
	vec2 uv = UV + drift * region.zw;
	float a = texture(TEXTURE, uv).a;
	if (uv.y > region.y + region.w) {
		a = 0.0;
	}
	vec2 cell = floor(uv / (TEXTURE_PIXEL_SIZE * grain));
	float n = hash(cell);
	// Some primeiro em cima (cabeça), por último nos pés.
	float gate = progress * 1.7 - (1.0 - local.y) * 0.5 - n * 0.6;
	float keep = 1.0 - smoothstep(0.0, 0.12, gate);
	float edge = smoothstep(-0.22, 0.0, gate) * keep;
	vec3 tone = mix(ash.rgb, ember.rgb, edge);
	COLOR = vec4(tone, a * keep * (0.85 - 0.35 * progress));
}
