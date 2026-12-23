shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;

#include "res://assets/shaders/color_space.gdshaderinc"

// Ondas de choque no piso. Cada instância é um quad do tamanho do raio final;
// INSTANCE_CUSTOM = (nascimento, duração, espessura relativa, intensidade).

uniform float time_sec = 0.0;

varying flat vec4 ring;
varying flat vec3 ring_color;

void vertex() {
	ring = INSTANCE_CUSTOM;
	ring_color = COLOR.rgb;
	if (time_sec > ring.x + ring.y || time_sec < ring.x) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	float t = clamp((time_sec - ring.x) / max(ring.y, 0.001), 0.0, 1.0);
	float radius = 1.0 - pow(1.0 - t, 3.0);
	float d = length(UV * 2.0 - 1.0);
	float band = 1.0 - smoothstep(0.0, ring.z * (1.0 - t * 0.6), abs(d - radius * (1.0 - ring.z)));
	float inside = smoothstep(radius, 0.0, d) * 0.18;
	ALBEDO = to_output(ring_color * (band + inside) * (1.0 - t) * ring.w, OUTPUT_IS_SRGB);
}
