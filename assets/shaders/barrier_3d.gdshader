shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;

#include "res://assets/shaders/color_space.gdshaderinc"

// Parede de energia da borda: acesa junto ao piso e no topo, e mais forte onde o Runner do
// jogador está perto — é o aviso de que bater ali custa o Arc.

uniform vec3 barrier_color : source_color = vec3(0.0, 0.9, 1.0);
uniform vec3 player_position = vec3(0.0);
uniform float time_sec = 0.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float h = 1.0 - UV.y;
	float near = exp(-distance(world_pos.xz, player_position.xz) * 0.11);
	float along = world_pos.x + world_pos.z;
	float rung = smoothstep(0.90, 1.0, abs(sin(along * 0.785)));
	float glow = pow(1.0 - h, 2.5) * 0.55 + smoothstep(0.90, 1.0, h) * 0.8;
	float alarm = near * (0.35 + 0.25 * sin(time_sec * 9.0 - h * 5.0));
	ALBEDO = to_output(to_linear(barrier_color, OUTPUT_IS_SRGB) * (glow * 0.55 + rung * 0.10 * (1.0 - h) + alarm * (0.35 + rung)), OUTPUT_IS_SRGB);
}
