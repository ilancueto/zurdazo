// El color del pasto en un punto de la cancha. Lo usan el piso (pasto) y las matas de cerca (matas).
// Antes de incluirlo hay que definir fino(x): cuánto cambia x de un píxel al otro.
uniform vec3 claro : source_color; uniform vec3 oscuro : source_color; uniform float gasto;
uniform sampler2D mata : filter_linear_mipmap_anisotropic, repeat_enable; // r: briznas, g y b: manchas
uniform float orilla = 9.0; // dónde empiezan las tribunas
float raya(float d, float w) { float a = fino(d) * 0.8 + 0.001; return 1.0 - smoothstep(w - a, w + a, abs(d)); }
float marco(vec2 q, float mx, float z1) {
	float v = raya(abs(q.x) - mx, 0.06) * step(0.0, q.y) * step(q.y, z1 + 0.06);
	float h = raya(q.y - z1, 0.06) * step(abs(q.x), mx + 0.06);
	return max(v, h);
}
vec3 cesped(vec2 p, vec3 a, vec3 b, float manchas, vec2 mira) {
	// Corte a máquina: franjas a lo ancho y, más suave, a lo largo.
	float s = p.y / 5.5, w = fino(s);
	float franja = smoothstep(0.25 - w, 0.25 + w, abs(fract(s * 0.5) - 0.5));
	float cruz = smoothstep(0.23, 0.27, abs(fract(p.x / 11.0) - 0.5));
	// Cada franja está peinada para el otro lado: brilla según desde dónde se la mira.
	vec2 v = abs(normalize(mira + vec2(1e-4)));
	float peine = (franja * 2.0 - 1.0) * (0.35 + 0.65 * v.y) * 0.8 + (cruz * 2.0 - 1.0) * (0.15 + 0.6 * v.x) * 0.55;
	vec3 c = mix(oscuro, claro, 0.5 + 0.5 * peine);
	c = mix(c, c * vec3(1.14, 1.0, 0.74), smoothstep(0.45, 0.85, manchas) * (0.12 + gasto * 0.6));
	c *= 0.87 + 0.26 * manchas;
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
	return c;
}
