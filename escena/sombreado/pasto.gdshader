shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#define fino(x) fwidth(x)
#include "res://escena/sombreado/cesped.gdshaderinc"
varying vec2 p;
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
	vec3 c = cesped(p, a, b, manchas, p - CAMERA_POSITION_WORLD.xz);
	// Pista de cemento afuera de la cancha y sombra al pie de las tribunas.
	float fuera = max(abs(p.x) - 37.2, abs(p.y - 52.5) - 56.9);
	c = mix(c, vec3(0.27, 0.26, 0.25) * (0.8 + 0.3 * manchas), smoothstep(-0.05, 0.05, fuera) * step(gasto, 0.9));
	c *= 1.0 - 0.45 * smoothstep(orilla - 3.0, orilla, -p.y);
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
