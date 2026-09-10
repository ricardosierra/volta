shader_type canvas_item;
render_mode unshaded;

uniform vec4 arc_color : source_color = vec4(0.4, 1.0, 0.9, 1.0);
uniform float overload_ratio : hint_range(0.0, 1.0) = 0.0;
uniform float length_ratio : hint_range(0.0, 1.0) = 0.0;
uniform float time = 0.0;

void fragment() {
	float distance_from_core = abs(UV.y - 0.5) * 2.0;
	float core = 1.0 - smoothstep(0.18, 0.72, distance_from_core);
	float halo = 1.0 - smoothstep(0.35, 1.0, distance_from_core);
	float pulse = 0.85 + 0.15 * sin(time * (5.0 + length_ratio * 10.0) + UV.x * 16.0);

	float overload = max(overload_ratio, length_ratio * 0.82);
	float warning_flash = 0.5 + 0.5 * sin(time * 18.0 + UV.x * 24.0);
	vec3 warning_color = vec3(1.0, 0.48, 0.12);
	vec3 color = arc_color.rgb * (0.72 + core * 0.38) * pulse;
	color = mix(color, warning_color, overload * overload * warning_flash * 0.75);

	float alpha = arc_color.a * max(0.55, 0.20 * halo + 0.82 * core);
	COLOR = vec4(color, clamp(alpha, 0.0, 1.0));
}
