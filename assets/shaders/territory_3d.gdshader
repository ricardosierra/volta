shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

#include "res://assets/shaders/color_space.gdshaderinc"

// Campo e território da arena 3D num único draw call.
//
// A malha é um plano na altura do TOPO das lajes de Claim. O fragmento segue o raio da
// câmera: se o topo cai em célula com dono, desenha o topo; senão continua até o piso e,
// se lá houver dono, o que se vê é a parede da laje. Dá volume sem criar malha por célula.
//
// Fronteira: cada pixel faz uma votação bilinear entre as 4 células vizinhas. A escada de
// células a 45 graus vira uma reta e a linha de borda sai da própria votação.
//
// Custo: 8 leituras de textura no caso comum (4 no topo, 4 no piso).

// R = dono atual, G = dono anterior, B/A = instante da troca (16 bits, 1/120 s).
uniform sampler2D state_tex : filter_nearest, repeat_disable;
uniform sampler2D colors_tex : filter_nearest, repeat_disable;
uniform int color_count = 8;
uniform vec2 grid_size = vec2(128.0, 128.0);
uniform float clock_ticks = 0.0;
uniform float time_sec = 0.0;
uniform float slab_height = 0.45;
uniform vec3 floor_color : source_color = vec3(0.04, 0.04, 0.05);
uniform vec3 grid_color : source_color = vec3(0.0, 0.9, 1.0);
uniform vec3 blocked_color : source_color = vec3(0.11, 0.11, 0.13);
// 0 = só preenchimento e borda; 1 = padrões, varredura e luz no piso.
uniform float detail = 1.0;
// Pulso do grid (0..1), dirigido pela música.
uniform float beat = 0.0;
// Final Push esquenta a malha do campo.
uniform float heat = 0.0;
uniform vec3 heat_color : source_color = vec3(1.0, 0.2, 0.2);
// Luz do Runner do jogador no piso: a malha só acende em volta dele e corre por baixo.
uniform vec2 lamp_cell = vec2(-1000.0);
uniform vec3 lamp_color : source_color = vec3(0.0, 0.9, 1.0);

const float NEUTRAL = 254.0;
const float BLOCKED = 255.0;
const float PENDING_AGE = 400.0;

varying vec2 cell_pos;
varying vec3 world_pos;

void vertex() {
	cell_pos = VERTEX.xz + grid_size * 0.5;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// x = dono visível agora, y = idade da troca em segundos.
vec2 read_cell(ivec2 c) {
	if (c.x < 0 || c.y < 0 || c.x >= int(grid_size.x) || c.y >= int(grid_size.y)) {
		return vec2(NEUTRAL, 99.0);
	}
	vec4 s = floor(texelFetch(state_tex, c, 0) * 255.0 + 0.5);
	float age = mod(clock_ticks - (s.b * 256.0 + s.a) + 65536.0, 65536.0) / 120.0;
	return age > PENDING_AGE ? vec2(s.g, 99.0) : vec2(s.r, age);
}

// Resultado: x = dono vencedor, y = folga até a fronteira (0 na linha, 1 no miolo),
// z = clarão de captura recente, w = peso somado das células com dono (luz no piso).
vec4 vote(vec2 p, out float spill_owner) {
	vec2 q = p - 0.5;
	vec2 b = floor(q);
	vec2 f = q - b;
	ivec2 c = ivec2(b);
	vec2 s0 = read_cell(c);
	vec2 s1 = read_cell(c + ivec2(1, 0));
	vec2 s2 = read_cell(c + ivec2(0, 1));
	vec2 s3 = read_cell(c + ivec2(1, 1));
	vec4 ids = vec4(s0.x, s1.x, s2.x, s3.x);
	vec4 ages = vec4(s0.y, s1.y, s2.y, s3.y);
	vec4 w = vec4((1.0 - f.x) * (1.0 - f.y), f.x * (1.0 - f.y), (1.0 - f.x) * f.y, f.x * f.y);

	float best = 0.0;
	float owner = NEUTRAL;
	spill_owner = NEUTRAL;
	float spill_best = 0.0;
	for (int i = 0; i < 4; i++) {
		vec4 same = vec4(equal(ids, vec4(ids[i])));
		float total = dot(w, same);
		if (total > best) {
			best = total;
			owner = ids[i];
		}
		if (ids[i] < NEUTRAL && total > spill_best) {
			spill_best = total;
			spill_owner = ids[i];
		}
	}
	float flash = dot(w, exp(-ages * 7.0) * vec4(lessThan(ids, vec4(NEUTRAL))));
	return vec4(owner, clamp(best * 2.0 - 1.0, 0.0, 1.0), flash, spill_best);
}

vec3 owner_color(float owner) {
	int index = int(owner + 0.5) % color_count;
	return texelFetch(colors_tex, ivec2(index, 0), 0).rgb;
}

float line(float coord, float period, float width) {
	float d = abs(fract(coord / period - 0.5) - 0.5) * period;
	float aa = fwidth(coord);
	return 1.0 - smoothstep(width, width + aa * 1.5, d);
}

// Um padrão por dono: a cor nunca é a única pista (acessibilidade).
float pattern(float owner, vec2 p) {
	int kind = int(owner + 0.5) % 6;
	if (kind == 0) { return line(p.x + p.y, 3.0, 0.16); }
	if (kind == 1) { return 1.0 - smoothstep(0.30, 0.42, length(fract(p / 2.0) * 2.0 - 1.0)); }
	if (kind == 2) { return max(line(p.x, 3.0, 0.10), line(p.y, 3.0, 0.10)); }
	if (kind == 3) { return line(p.y + abs(fract(p.x / 4.0) * 4.0 - 2.0), 3.0, 0.16); }
	if (kind == 4) { return line(p.y, 2.0, 0.16); }
	return line(p.x - p.y, 3.0, 0.16);
}

vec3 shade_floor(vec2 p, float spill_owner, float spill, bool srgb_out) {
	float minor = max(line(p.x, 4.0, 0.015), line(p.y, 4.0, 0.015));
	float major = max(line(p.x, 16.0, 0.05), line(p.y, 16.0, 0.05));
	vec3 mesh = mix(to_linear(grid_color, srgb_out), to_linear(heat_color, srgb_out), heat);
	float lamp = exp(-distance(p, lamp_cell) * 0.13);
	vec3 col = to_linear(floor_color, srgb_out) + mesh * (minor * 0.010 + major * (0.028 + 0.04 * beat + 0.05 * heat));
	// O grão desfaz os degraus de 8 bits do degradê escuro.
	float grain = fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	col += to_linear(lamp_color, srgb_out) * lamp * (0.030 + minor * 0.075 + major * 0.10) + vec3(grain * 0.0022);
	if (detail > 0.5 && spill_owner < NEUTRAL) {
		col += owner_color(spill_owner) * spill * spill * 0.30;
	}
	return col;
}

vec3 shade_top(vec4 v, vec2 p, bool srgb_out) {
	if (v.x > 254.5) {
		return to_linear(blocked_color, srgb_out) * (0.8 + 0.5 * v.y);
	}
	vec3 c = owner_color(v.x);
	float edge = 1.0 - smoothstep(0.16, 0.16 + fwidth(v.y) * 1.5, v.y);
	float inner = pow(1.0 - v.y, 2.0);
	// Abaixo do corpo e do rastro na hierarquia (art-direction §2): área grande, cor contida.
	float fill = 0.17 + 0.10 * inner;
	if (detail > 0.5) {
		fill += pattern(v.x, p) * 0.05;
	}
	float sweep = 0.85 + 0.35 * sin((p.x + p.y) * 0.22 - time_sec * 1.8);
	vec3 col = c * fill + c * edge * sweep;
	return col + mix(c, vec3(1.0), 0.25) * v.z * 0.45;
}

void fragment() {
	vec3 ray = normalize(world_pos - CAMERA_POSITION_WORLD);
	float top_spill;
	vec4 top = vote(cell_pos, top_spill);
	vec3 col;
	if (top.x != NEUTRAL) {
		col = shade_top(top, cell_pos, OUTPUT_IS_SRGB);
	} else {
		vec2 base_pos = cell_pos + ray.xz / max(0.05, -ray.y) * slab_height;
		float spill_owner;
		vec4 base = vote(base_pos, spill_owner);
		if (base.x == NEUTRAL) {
			col = shade_floor(base_pos, spill_owner, base.w, OUTPUT_IS_SRGB);
		} else if (base.x > 254.5) {
			col = to_linear(blocked_color, OUTPUT_IS_SRGB) * 0.55;
		} else {
			// Parede: acesa em cima (perto da linha de borda), apagada junto ao piso.
			col = owner_color(base.x) * mix(0.62, 0.20, base.y) + vec3(base.z * 0.3);
		}
	}
	ALBEDO = to_output(col, OUTPUT_IS_SRGB);
}
