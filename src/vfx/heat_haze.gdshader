shader_type canvas_item;
render_mode unshaded;
// Ar tremendo de calor em volta das chamas grandes: lê a tela já desenhada
// e a desloca um pouco, em ondas que sobem. A força some na borda do
// retângulo do nó (elipse) e com [strength] (o nó apaga com o tempo).
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength = 0.0;
// A tela lida vem sem o escuro do cenário (CanvasModulate); o nó repõe.
uniform vec4 tint : source_color = vec4(1.0);

void fragment() {
	vec2 p = UV - vec2(0.5);
	float mask = clamp(1.0 - length(p * vec2(2.0, 2.0)), 0.0, 1.0);
	mask = mask * mask;
	float wave = sin(UV.y * 46.0 + TIME * 9.0) * 0.6 + sin(UV.y * 21.0 - UV.x * 13.0 + TIME * 6.0) * 0.4;
	vec2 shift = vec2(wave, wave * 0.35) * strength * mask * SCREEN_PIXEL_SIZE * 2.2;
	// A borda some lisa: sem caixa mesmo se a tela lida sair um tom diferente.
	COLOR = vec4(texture(screen_tex, SCREEN_UV + shift).rgb * tint.rgb, smoothstep(0.0, 0.35, mask));
}
