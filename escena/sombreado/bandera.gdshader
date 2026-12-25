shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 c1 : source_color; uniform vec3 c2 : source_color; uniform vec3 luz : source_color = vec3(1.0); uniform float euforia;
varying float onda; varying float tipo;
void vertex() {
	float a = COLOR.a, u = UV.x;
	tipo = COLOR.r;
	float t = TIME * (2.6 + a + euforia * 3.0) + a * 30.0;
	onda = sin(u * 7.0 - t * 2.0) * u;
	VERTEX.z += onda * 0.28;
	VERTEX.y += sin(u * 4.0 - t * 1.6) * 0.12 * u + sin(t * 0.7) * 0.25 * (0.4 + u);
	VERTEX.x += sin(t * 0.5) * 0.35;
}
void fragment() {
	float k = tipo < 0.35 ? step(0.333, UV.y) * step(UV.y, 0.666) : (tipo < 0.7 ? step(0.5, fract(UV.x * 2.5)) : step(0.5, UV.y));
	ALBEDO = mix(c1, c2, k) * (0.82 + 0.25 * onda) * luz;
}
