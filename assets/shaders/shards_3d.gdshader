shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords;

#include "res://assets/shaders/color_space.gdshaderinc"

// Estilhaços geométricos: a trajetória inteira sai do shader (posição inicial na transform
// da instância, velocidade e instante em INSTANCE_CUSTOM). A CPU só escreve ao nascer.

uniform float time_sec = 0.0;
uniform float gravity = 34.0;
uniform float life_sec = 0.75;

varying flat vec3 shard_color;
varying float fade;

mat3 spin(vec3 axis, float angle) {
	float s = sin(angle);
	float c = cos(angle);
	float k = 1.0 - c;
	return mat3(
		vec3(k * axis.x * axis.x + c, k * axis.x * axis.y + axis.z * s, k * axis.z * axis.x - axis.y * s),
		vec3(k * axis.x * axis.y - axis.z * s, k * axis.y * axis.y + c, k * axis.y * axis.z + axis.x * s),
		vec3(k * axis.z * axis.x + axis.y * s, k * axis.y * axis.z - axis.x * s, k * axis.z * axis.z + c));
}

void vertex() {
	float age = time_sec - INSTANCE_CUSTOM.x;
	float t = clamp(age / life_sec, 0.0, 1.0);
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 velocity = INSTANCE_CUSTOM.yzw;
	vec3 travelled = velocity * (1.0 - exp(-age * 2.2)) / 2.2;
	travelled.y = max(velocity.y * age - 0.5 * gravity * age * age, -origin.y + 0.5);
	vec3 axis = normalize(vec3(velocity.z, 0.6, -velocity.x) + vec3(0.001));
	float alive = step(0.0, age) * step(age, life_sec);
	VERTEX = origin + spin(axis, age * 11.0) * (VERTEX - origin) * (1.0 - t * t) * alive + travelled;
	shard_color = COLOR.rgb;
	fade = 1.0 - t;
}

void fragment() {
	ALBEDO = to_output(mix(shard_color, vec3(1.0), fade * fade * 0.55) * (0.7 + 0.7 * fade), OUTPUT_IS_SRGB);
}
