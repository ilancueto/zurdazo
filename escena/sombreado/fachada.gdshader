shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// El estadio por fuera: columnas, bandejas y franja con los colores. UV en metros (a lo largo, desde el piso).
uniform vec3 c1 : source_color; uniform vec3 c2 : source_color; uniform vec3 cemento : source_color;
uniform float alto = 20.0; uniform float estilo = 0.0; uniform float noche = 0.0;
void fragment() {
	float x = UV.x, y = UV.y;
	float col = abs(fract(x / 6.0) - 0.5) * 6.0;
	float columna = smoothstep(2.45, 2.55, col);
	float bandeja = step(0.82, fract(y / 4.2));
	vec3 hueco = mix(vec3(0.10, 0.11, 0.14), vec3(1.0, 0.82, 0.5), noche * step(0.35, fract(sin(floor(x / 6.0) * 12.9 + floor(y / 4.2) * 78.2) * 43758.5)) * 0.8);
	vec3 c = mix(hueco, cemento, max(columna, bandeja));
	if (estilo > 0.5) { // piel de paneles, para los modernos
		vec2 r = vec2(x * 0.5 + y * 0.25, x * 0.5 - y * 0.25);
		vec2 f = abs(fract(r) - 0.5);
		float panel = smoothstep(0.02, 0.05, min(0.5 - f.x, 0.5 - f.y));
		float cual = fract(sin(dot(floor(r), vec2(12.9, 78.2))) * 43758.5);
		c = mix(cemento * 0.7, mix(cemento, c1, step(0.55, cual) * 0.85), panel);
		EMISSION = c * noche * 0.35 * panel;
	}
	float franja = step(alto - 3.4, y);
	c = mix(c, mix(c1, c2, step(y, alto - 2.4) ), franja);
	c = mix(c, c1 * 0.8, step(y, 1.1));
	ALBEDO = c;
	EMISSION += hueco * noche * (1.0 - max(columna, bandeja)) * (1.0 - franja) * (1.0 - step(0.5, estilo)) * 0.6;
	ROUGHNESS = 1.0;
}
