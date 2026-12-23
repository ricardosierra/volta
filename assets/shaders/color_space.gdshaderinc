// Os shaders da partida fazem conta em luz linear. No renderizador mobile o motor entrega as
// cores já lineares e codifica a saída; no Compatibility (web e aparelhos sem Vulkan) ele não
// faz nem uma coisa nem outra (OUTPUT_IS_SRGB). Sem isto, um preenchimento de 17 % de luz sai
// quase preto lá; só com a saída corrigida, o piso sai cinza.

// Cor de uniform `source_color` -> linear.
vec3 to_linear(vec3 color, bool srgb_output) {
	return srgb_output ? mix(color / 12.92, pow((color + 0.055) / 1.055, vec3(2.4)), step(0.04045, color)) : color;
}

// Resultado linear -> o que a saída espera.
vec3 to_output(vec3 light, bool srgb_output) {
	light = max(light, vec3(0.0));
	return srgb_output ? mix(light * 12.92, 1.055 * pow(light, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, light)) : light;
}
