shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

#include "res://assets/shaders/color_space.gdshaderinc"

// O fundo além da parede: uma malha larga e apagada bem abaixo do campo. Por estar longe,
// corre mais devagar que o piso quando a câmera anda, e é isso que dá altura ao campo.

uniform vec3 back_color : source_color = vec3(0.04, 0.04, 0.05);
uniform vec3 mesh_color : source_color = vec3(0.0, 0.9, 1.0);
uniform vec2 field_half = vec2(64.0);
uniform float fade_cells = 26.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float line(float coord, float period, float width) {
	float d = abs(fract(coord / period - 0.5) - 0.5) * period;
	return 1.0 - smoothstep(width, width + fwidth(coord) * 1.5, d);
}

void fragment() {
	vec2 beyond = max(abs(world_pos.xz) - field_half, vec2(0.0));
	float fade = exp(-length(beyond) / fade_cells);
	float mesh = max(line(world_pos.x, 8.0, 0.05), line(world_pos.z, 8.0, 0.05));
	ALBEDO = to_output(to_linear(back_color, OUTPUT_IS_SRGB) + to_linear(mesh_color, OUTPUT_IS_SRGB) * fade * (0.012 + mesh * 0.055), OUTPUT_IS_SRGB);
}
