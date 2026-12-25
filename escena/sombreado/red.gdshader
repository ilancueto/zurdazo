shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;
uniform vec3 golpe; uniform float fuerza; uniform vec3 empuje; uniform float luz = 1.0; uniform float visible = 1.0;
varying float lejos;
void vertex() {
	float d = distance(VERTEX, golpe);
	// No da más que lo que deja el paño: el mismo tope que usa la física.
	vec3 va = clamp(empuje, vec3(-COLOR.r), vec3(COLOR.r));
	VERTEX += va * fuerza * (exp(-d * d * 3.2) * 0.65 + exp(-d * d * 0.55) * 0.35);
	// El paño cuelga apenas y respira.
	VERTEX.z += sin(TIME * 1.3 + VERTEX.x * 1.7) * 0.012 * COLOR.r;
}
void fragment() {
	vec2 g = abs(fract(UV) - 0.5);
	vec2 w = fwidth(UV);
	vec2 h = smoothstep(vec2(0.5) - 0.045 - w, vec2(0.5) - 0.02 - w * 0.15, g);
	float hilo = max(h.x, h.y);
	// De lejos la red se vuelve un velo parejo en vez de titilar.
	float velo = smoothstep(0.25, 0.7, max(w.x, w.y));
	ALBEDO = vec3(0.92, 0.94, 0.97) * luz;
	ALPHA = mix(hilo * 0.82, 0.2, velo) * visible;
}
