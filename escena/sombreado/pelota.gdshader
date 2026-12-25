shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
// Icosaedro truncado: 12 pentágonos pintados, 20 hexágonos y las costuras entre todos.
uniform vec3 c1 : source_color;
uniform vec3 c2 : source_color;
varying vec3 n;
void vertex() { n = NORMAL; }
void fragment() {
	const float f = 1.618034;
	vec3 q = normalize(n);
	float a = -1.0, b = -1.0, esa = 0.0; // las dos caras más cercanas
	vec3 v[6] = vec3[](vec3(0, 1, f), vec3(0, 1, -f), vec3(1, f, 0), vec3(-1, f, 0), vec3(f, 0, 1), vec3(f, 0, -1));
	for (int i = 0; i < 6; i++) {
		float d = abs(dot(q, normalize(v[i]))) * 1.0085; // el pentágono es un poco más chico
		d = abs(dot(q, normalize(v[i]))) - 0.0135;
		if (d > a) { b = a; a = d; esa = 1.0; } else if (d > b) b = d;
	}
	const float g = 0.618034;
	vec3 h[10] = vec3[](vec3(1, 1, 1), vec3(1, 1, -1), vec3(1, -1, 1), vec3(-1, 1, 1), vec3(0, g, f), vec3(0, -g, f), vec3(g, f, 0), vec3(-g, f, 0), vec3(f, 0, g), vec3(f, 0, -g));
	for (int i = 0; i < 10; i++) {
		float d = abs(dot(q, normalize(h[i])));
		if (d > a) { b = a; a = d; esa = 0.0; } else if (d > b) b = d;
	}
	float costura = smoothstep(0.0, 0.016 + fwidth(a), a - b);
	vec3 c = mix(c1, c2, esa);
	ALBEDO = c * mix(0.55, 1.0, costura);
	ROUGHNESS = 0.42;
	SPECULAR = 0.45;
}
