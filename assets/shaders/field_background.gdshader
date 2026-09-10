shader_type canvas_item;
render_mode unshaded;

uniform vec4 bg_color : source_color = vec4(0.027, 0.082, 0.133, 1.0);
uniform vec4 grid_color : source_color = vec4(0.20, 0.70, 0.76, 0.16);
uniform vec2 grid_scale = vec2(32.0, 32.0);
uniform float time;

void fragment() {
	vec2 grid_uv = fract(UV * grid_scale);
	float vertical = 1.0 - smoothstep(0.0, 0.035, min(grid_uv.x, 1.0 - grid_uv.x));
	float horizontal = 1.0 - smoothstep(0.0, 0.035, min(grid_uv.y, 1.0 - grid_uv.y));
	float grid_line = max(vertical, horizontal);
	float pulse = 0.72 + 0.28 * sin(time * 0.45 + UV.y * 5.0);

	vec2 centered = UV - vec2(0.5);
	float distance_from_center = length(centered);
	float vignette = 1.0 - smoothstep(0.30, 0.78, distance_from_center);
	float center_glow = exp(-distance_from_center * 5.0) * 0.07;

	vec3 color = bg_color.rgb + grid_color.rgb * grid_line * grid_color.a * pulse;
	color += vec3(0.05, 0.16, 0.20) * center_glow;
	color *= 0.72 + vignette * 0.28;
	COLOR = vec4(color, 1.0);
}
