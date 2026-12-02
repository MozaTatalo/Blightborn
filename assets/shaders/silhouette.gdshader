shader_type canvas_item;
render_mode unshaded;
// Silhueta chapada: pinta de uma cor só tudo que o sprite tem de opaco.
// Usada pelo contorno dos pontos interativos (InteractOutline).

uniform vec4 tint : source_color = vec4(1.0);
// Recorte do sprite no atlas, em UV (x, y, largura, altura). Fora dele não
// se pinta nada: sem isso a borda puxa pixels da peça vizinha no atlas.
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);

void fragment() {
	vec2 edge = TEXTURE_PIXEL_SIZE * 0.25;
	vec2 inside = step(region.xy + edge, UV) * step(UV, region.xy + region.zw - edge);
	COLOR = vec4(tint.rgb, step(0.5, texture(TEXTURE, UV).a) * inside.x * inside.y * tint.a);
}
