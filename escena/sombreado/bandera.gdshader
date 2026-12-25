shader_type spatial;
render_mode unshaded, cull_disabled;
// Bandera con palo: el hincha la hamaca desde la mano (el origen) y el paño ondea cada vez más hacia la punta.
uniform vec3 c1 : source_color; uniform vec3 c2 : source_color; uniform vec3 luz : source_color = vec3(1.0); uniform float euforia; uniform float aliento;
varying float pliegue; varying float tipo; varying float palo;
void vertex() {
	float a = COLOR.a, u = max(UV.x, 0.0);
	tipo = COLOR.r;
	palo = step(UV.x, -0.5);
	float t = TIME * (1.5 + 0.5 * a) + a * 30.0;
	float hamaca = sin(t);
	float giro = hamaca * (0.28 + 0.3 * euforia) - 0.1;
	// El paño queda atrás del movimiento del palo.
	float f = u * 6.0 - t * 4.2;
	VERTEX.z += sin(f) * 0.17 * u * (1.0 - palo);
	VERTEX.y += (sin(f * 0.7 + 1.0) * 0.06 - 0.16 * u + cos(t) * 0.22 * u) * (1.0 - palo);
	VERTEX.x *= mix(1.0, 0.86 + 0.08 * cos(t), 1.0 - palo);
	pliegue = cos(f) * smoothstep(0.0, 0.35, u);
	float c = cos(giro), s = sin(giro);
	VERTEX.xy = vec2(VERTEX.x * c - VERTEX.y * s, VERTEX.x * s + VERTEX.y * c);
}
void fragment() {
	float k = tipo < 0.35 ? step(0.333, UV.y) * step(UV.y, 0.666) : (tipo < 0.7 ? step(0.5, fract(UV.x * 2.5)) : step(0.5, UV.y));
	vec3 pano = mix(c1, c2, k) * (0.86 + 0.2 * pliegue);
	ALBEDO = mix(pano, vec3(0.55, 0.47, 0.36), palo) * luz;
}
