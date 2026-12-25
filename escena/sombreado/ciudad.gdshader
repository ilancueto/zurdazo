shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Edificios en un solo dibujo: ventanas por metros del mundo. COLOR.a: azar.
uniform float noche = 0.0;
varying vec3 lugar; varying vec3 cara; varying float dado;
void vertex() { vec3 e = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)); lugar = VERTEX * e; cara = NORMAL; dado = COLOR.a; }
void fragment() {
	float x = abs(cara.x) > 0.5 ? lugar.z : lugar.x;
	vec2 q = vec2(x / 2.6, lugar.y / 3.0);
	vec2 f = abs(fract(q) - 0.5);
	float cerca = 1.0 - smoothstep(0.4, 1.2, fwidth(q.x));
	float v = step(f.x, 0.26) * step(f.y, 0.28) * step(abs(cara.y), 0.5);
	float prende = step(0.62, fract(sin(dot(floor(q) + dado * 91.0, vec2(12.9, 78.2))) * 43758.5)) * noche;
	vec3 c = COLOR.rgb * (abs(cara.y) > 0.5 ? 0.7 : 1.0);
	c = mix(c, c * 0.8 + vec3(0.05, 0.07, 0.13), noche);
	ALBEDO = mix(c, mix(vec3(0.17, 0.22, 0.29), c, 1.0 - max(cerca, 0.35)), v * 0.85);
	EMISSION = vec3(1.0, 0.78, 0.42) * mix(0.105 * noche * step(abs(cara.y), 0.5), v * prende * 0.85, cerca);
}
