shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;

#include "res://assets/shaders/color_space.gdshaderinc"

// Esteira curta atrás do Runner (art-direction §3): larga no corpo, some em ponta.
// A malha é uma tira de 0 a 1 em Y; cada vértice procura o seu lugar na lista de posições
// recentes. Assim a tira acompanha a curva sem refazer malha na CPU.

const int POINTS = 12;

uniform vec3 wake_color : source_color = vec3(0.0, 0.9, 1.0);
// Posições recentes em (x, z) do mundo; o índice 0 é o corpo.
uniform vec2 trail[POINTS];
uniform float floor_height = 0.5;
uniform float half_width = 1.25;
uniform float strength = 0.6;

void vertex() {
	float at = clamp(UV.y, 0.0, 1.0) * float(POINTS - 1);
	int i = min(int(at), POINTS - 2);
	vec2 point = mix(trail[i], trail[i + 1], at - float(i));
	vec2 along = trail[max(i - 1, 0)] - trail[min(i + 2, POINTS - 1)];
	float reach = length(along);
	vec2 side = reach > 0.01 ? vec2(-along.y, along.x) / reach : vec2(0.0);
	point += side * (UV.x - 0.5) * 2.0 * half_width * (1.0 - UV.y * 0.85);
	VERTEX = vec3(point.x, floor_height, point.y);
}

void fragment() {
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	float fade = 1.0 - UV.y;
	ALBEDO = to_output(to_linear(wake_color, OUTPUT_IS_SRGB) * smoothstep(0.0, 0.7, across) * fade * strength, OUTPUT_IS_SRGB);
}
