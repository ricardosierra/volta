shader_type canvas_item;
render_mode unshaded;

uniform sampler2D palette : filter_nearest;
uniform sampler2D indexed_texture : filter_nearest;
uniform float time : hint_range(0.0, 1000.0);
uniform float palette_size = 4.0;
uniform vec2 grid_size = vec2(128.0, 128.0);
uniform float fill_alpha : hint_range(0.0, 1.0) = 0.55;

float decode_owner(float encoded) {
	return floor(encoded * 255.0 + 0.5);
}

float owner_at(vec2 uv) {
	vec2 safe_uv = clamp(uv, vec2(0.001), vec2(0.999));
	return decode_owner(texture(indexed_texture, safe_uv).r);
}

void fragment() {
	float owner = owner_at(UV);
	if (owner < 1.0 || owner >= 255.0) {
		COLOR = vec4(0.0);
	} else {
		float owner_index = owner - 1.0;
		vec4 base_color = texture(palette, vec2((owner_index + 0.5) / palette_size, 0.5));
		vec2 texel = 1.0 / grid_size;
		float edge = 0.0;
		edge = max(edge, step(0.5, abs(owner - owner_at(UV + vec2(texel.x, 0.0)))));
		edge = max(edge, step(0.5, abs(owner - owner_at(UV - vec2(texel.x, 0.0)))));
		edge = max(edge, step(0.5, abs(owner - owner_at(UV + vec2(0.0, texel.y)))));
		edge = max(edge, step(0.5, abs(owner - owner_at(UV - vec2(0.0, texel.y)))));

		vec2 cell = floor(UV * grid_size);
		float diagonal = step(0.5, fract((cell.x + cell.y + owner_index) * 0.5));
		float dot_pattern = 1.0 - step(0.38, length(fract(UV * grid_size) - vec2(0.5)));
		float pattern = mix(diagonal, dot_pattern, mod(owner_index, 2.0));
		float sweep = 0.5 + 0.5 * sin(time * 0.8 + (UV.x + UV.y) * 4.0);

		vec3 color = base_color.rgb * (0.94 + pattern * 0.10 + sweep * 0.025);
		color += base_color.rgb * edge * (0.18 + sweep * 0.12);
		COLOR = vec4(color, fill_alpha + edge * 0.18);
	}
}
