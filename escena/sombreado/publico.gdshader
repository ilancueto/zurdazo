shader_type spatial;
render_mode unshaded, cull_disabled;
// Hinchas: plancha de 8 x 2 figuras y, abajo, la máscara de la remera. COLOR.rgb: remera. COLOR.a: azar.
uniform sampler2D plancha : source_color, filter_linear_mipmap, repeat_disable;
uniform float fotos; uniform float euforia; uniform float aliento; uniform vec3 luz : source_color = vec3(1.0);
varying vec3 tono; varying vec2 celda; varying float tinte; varying float destello;
void vertex() {
	float azar = COLOR.a;
	float quien = floor(fract(azar * 13.7) * 8.0);
	float anima = max(euforia, aliento * step(0.45, fract(azar * 5.3)));
	float ritmo = 1.15 * 6.2831;
	// Alentando saltan todos al compás; el gol los desordena.
	float salto = mix(abs(sin(TIME * ritmo * 0.5 + azar * 0.9)), abs(sin(TIME * (5.0 + azar * 4.0) + azar * 40.0)), step(0.3, euforia));
	VERTEX.y += salto * 0.26 * anima + sin(TIME * (0.8 + azar) + azar * 40.0) * 0.012;
	VERTEX.x += sin(TIME * 1.1 + azar * 30.0) * 0.03;
	float arriba = step(0.35 + 0.4 * fract(azar * 3.1), anima);
	celda = vec2(quien, arriba);
	tono = COLOR.rgb;
	tinte = 0.82 + 0.3 * fract(azar * 9.1);
	destello = fotos * step(0.9965 - 0.012 * euforia, fract(sin(azar * 917.0 + floor(TIME * 9.0 + azar * 9.0) * 3.17) * 43758.5));
	if (fract(azar * 17.0) > 0.5) UV.x = 1.0 - UV.x;
}
void fragment() {
	vec2 u = clamp(UV, 0.01, 0.99);
	vec2 q = (celda + u) / vec2(8.0, 4.0);
	vec4 c = texture(plancha, q);
	float m = texture(plancha, q + vec2(0.0, 0.5)).r;
	float luzca = destello * smoothstep(0.11, 0.0, length((UV - vec2(0.5, 0.3)) * vec2(1.0, 1.5)));
	if (c.a < 0.45 && luzca < 0.1) discard;
	ALBEDO = mix(c.rgb, c.rgb * tono * 1.05, m) * tinte * luz * mix(0.72, 1.06, smoothstep(0.95, 0.3, UV.y)) + vec3(2.4, 2.5, 2.7) * luzca;
}
