shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform vec3 claro : source_color; uniform vec3 oscuro : source_color; uniform float gasto;
uniform sampler2D mata : filter_linear_mipmap_anisotropic, repeat_enable; // r: briznas, g y b: manchas
uniform float orilla = 9.0; // dónde empiezan las tribunas
varying vec2 p;
float raya(float d, float w) { float a = fwidth(d) * 0.8 + 0.001; return 1.0 - smoothstep(w - a, w + a, abs(d)); }
float marco(vec2 q, float mx, float z1) {
	float v = raya(abs(q.x) - mx, 0.06) * step(0.0, q.y) * step(q.y, z1 + 0.06);
	float h = raya(q.y - z1, 0.06) * step(abs(q.x), mx + 0.06);
	return max(v, h);
}
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec3 a = texture(mata, p * 0.5).rgb;
#ifdef LIVIANO
	vec3 b = texture(mata, p.yx * 0.03 + 0.3).rgb;
	float manchas = b.g * 0.6 + b.b * 0.4;
#else
	vec3 b = texture(mata, p.yx * 0.071 + 0.3).rgb;
	float manchas = texture(mata, p * 0.017).g * 0.55 + b.b * 0.45;
#endif
	// Corte a máquina: franjas a lo ancho y, más suave, a lo largo.
	float s = p.y / 5.5, w = fwidth(s);
	float franja = smoothstep(0.25 - w, 0.25 + w, abs(fract(s * 0.5) - 0.5));
	float cruz = smoothstep(0.23, 0.27, abs(fract(p.x / 11.0) - 0.5));
	vec3 c = mix(oscuro, claro, franja * 0.75 + cruz * 0.25);
	c = mix(c, c * vec3(1.2, 1.04, 0.72), smoothstep(0.45, 0.8, manchas) * (0.2 + gasto * 0.75));
	c *= 0.78 + 0.44 * manchas;
	c *= mix(0.62, 1.36, a.r);
	// Tierra donde más se pisa.
	float pisado = smoothstep(7.5, 1.0, length((p - vec2(0.0, 2.2)) * vec2(0.75, 1.35))) + smoothstep(1.3, 0.2, length(p - vec2(0.0, 11.0))) * 0.7;
	float barro = smoothstep(0.35, 0.75, pisado * (0.4 + b.b * 0.9) * (0.25 + gasto) + (a.r - 0.5) * 0.2);
	c = mix(c, vec3(0.30, 0.205, 0.12) * (0.75 + 0.5 * a.r), barro * 0.85);
	float l = raya(p.y, 0.06) * step(abs(p.x), 34.0);
	l = max(l, raya(abs(p.x) - 34.0, 0.06) * step(0.0, p.y));
	l = max(l, raya(p.y - 105.0, 0.06) * step(abs(p.x), 34.0));
	l *= step(p.y, 105.06);
	vec2 e = vec2(p.x, 105.0 - p.y); // el área de enfrente
	l = max(l, max(marco(p, 9.16, 5.5), marco(e, 9.16, 5.5)));
	l = max(l, max(marco(p, 20.16, 16.5), marco(e, 20.16, 16.5)));
	float de = length(e - vec2(0.0, 11.0));
	l = max(l, max(raya(de - 9.15, 0.06) * step(16.5, e.y), 1.0 - smoothstep(0.1, 0.14, de)));
	float dp = length(p - vec2(0.0, 11.0));
	l = max(l, raya(dp - 9.15, 0.06) * step(16.5, p.y));
	l = max(l, 1.0 - smoothstep(0.1, 0.14, dp));
	l = max(l, raya(p.y - 52.5, 0.06) * step(abs(p.x), 34.0));
	l = max(l, raya(length(p - vec2(0.0, 52.5)) - 9.15, 0.06));
	l = max(l, raya(length(vec2(abs(p.x) - 34.0, p.y)) - 1.0, 0.06) * step(0.0, p.y) * step(abs(p.x), 34.0));
	// La cal queda sobre las briznas: se corta un poco.
	c = mix(c, vec3(0.80, 0.83, 0.78) * (0.82 + 0.3 * a.r), l * clamp(0.96 - gasto * 0.55 * b.b - (0.5 - a.r) * 0.35, 0.0, 1.0));
	// Pista de cemento afuera de la cancha y sombra al pie de las tribunas.
	float fuera = max(abs(p.x) - 37.2, abs(p.y - 52.5) - 56.9);
	c = mix(c, vec3(0.27, 0.26, 0.25) * (0.8 + 0.3 * manchas), smoothstep(-0.05, 0.05, fuera) * step(gasto, 0.9));
	c *= 1.0 - 0.45 * smoothstep(orilla - 3.0, orilla, -p.y);
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
