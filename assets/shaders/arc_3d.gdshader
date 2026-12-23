shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://assets/shaders/color_space.gdshaderinc"

// O fio incandescente do Arc. Cada instância é um trecho curto; INSTANCE_CUSTOM.x guarda a
// distância percorrida até ali, para o pulso correr do começo até o Runner.
// Brilho e frequência crescem com o comprimento: o risco é sentido antes de ser lido.

uniform vec3 arc_color : source_color = vec3(0.0, 0.9, 1.0);
uniform vec3 warning_color : source_color = vec3(1.0, 0.69, 0.13);
uniform float head_distance = 0.0;
uniform float time_sec = 0.0;
// 0..1: quão longo está o Arc em relação ao teto de risco.
uniform float danger = 0.0;
// 0..1: perto do Overload; puxa para o âmbar e cintila a cauda.
uniform float overload = 0.0;
// 1 = Arc Guard ativo (células antigas incortáveis brilham em branco).
uniform float guarded = 0.0;
// Fim do Arc: 0 = vivo, 1 = sumiu. Some da origem para a ponta.
uniform float dissolve = 0.0;
// 1 = o Arc virou Claim (clareia e afunda); 0 = foi cortado ou perdido (apaga).
uniform float sealed = 0.0;

varying float height01;
varying float along;
varying float across;

void vertex() {
	along = INSTANCE_CUSTOM.x;
	height01 = VERTEX.y + 0.5;
	across = VERTEX.z * 2.0;
	float progress = clamp(dissolve * 1.6 - (along / max(head_distance, 0.001)) * 0.6, 0.0, 1.0);
	// A malha vai de 0 (piso) a 1 (topo); ao sumir, afunda abaixo do piso.
	VERTEX.y = height01 * (1.0 - progress) - 0.5 * progress;
	VERTEX.z *= 1.0 - progress * (1.0 - sealed);
}

void fragment() {
	float from_head = head_distance - along;
	float speed = mix(9.0, 22.0, danger);
	float wave = 0.5 + 0.5 * sin(from_head * 0.55 + time_sec * speed);
	float tip = exp(-from_head * 0.35);
	vec3 base = mix(to_linear(arc_color, OUTPUT_IS_SRGB), to_linear(warning_color, OUTPUT_IS_SRGB), overload * (0.55 + 0.45 * step(0.5, fract(time_sec * 6.0 + along * 0.13))));
	base = mix(base, vec3(1.0), guarded * 0.75);
	// A cor de quem fez o rastro ocupa quase toda a largura; o claro é só o fio do meio.
	float body = mix(0.22, 0.78, height01);
	float core = (1.0 - smoothstep(0.20, 0.50, abs(across))) * smoothstep(0.93, 1.0, height01);
	vec3 col = base * body * (0.85 + 0.35 * danger + wave * mix(0.12, 0.55, danger));
	col = mix(col, vec3(1.0), core * (0.42 + 0.25 * danger + 0.33 * tip));
	col = mix(col, vec3(1.0), sealed * dissolve * 0.7);
	ALBEDO = to_output(col, OUTPUT_IS_SRGB);
}
