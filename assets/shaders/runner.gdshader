shader_type canvas_item;
render_mode unshaded;

uniform vec4 tint_color : source_color = vec4(1.0);

void fragment() {
	vec4 tex_color = texture(TEXTURE, UV);
	float luma = dot(tex_color.rgb, vec3(0.299, 0.587, 0.114));
	float glow = smoothstep(0.15, 1.0, luma);
	COLOR = vec4(tint_color.rgb * (0.78 + glow * 0.32), tex_color.a * tint_color.a);
}
