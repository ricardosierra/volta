shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://assets/shaders/color_space.gdshaderinc"

// A lateral do campo: acesa na quina com o piso e perdida no fundo.

uniform vec3 edge_color : source_color = vec3(0.0, 0.9, 1.0);
uniform vec3 back_color : source_color = vec3(0.04, 0.04, 0.05);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float down = UV.y;
	float rib = smoothstep(0.93, 1.0, abs(cos((world_pos.x + world_pos.z) * 0.3927)));
	float glow = pow(1.0 - down, 3.0) * 0.16 + rib * (1.0 - down) * 0.10;
	ALBEDO = to_output(to_linear(back_color, OUTPUT_IS_SRGB) + to_linear(edge_color, OUTPUT_IS_SRGB) * glow, OUTPUT_IS_SRGB);
}
