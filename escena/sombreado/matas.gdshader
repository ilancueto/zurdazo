shader_type spatial;
render_mode skip_vertex_transform, diffuse_lambert, specular_disabled, cull_disabled;
// Briznas de verdad cerca de la cámara. Las matas no se mueven: acá se envuelven alrededor de donde se mira.
// COLOR.r: altura en la brizna. COLOR.g: azar de la brizna.
#define fino(x) 0.01
#include "res://escena/sombreado/cesped.gdshaderinc"
uniform float lado = 10.0;
uniform float alto = 0.055; // metros
varying vec3 tinte;
void vertex() {
	vec3 frente = -INV_VIEW_MATRIX[2].xyz;
	vec2 medio = CAMERA_POSITION_WORLD.xz + normalize(frente.xz + vec2(1e-4)) * (lado * 0.5 + 0.6);
	vec2 base = MODEL_MATRIX[3].xz;
	vec2 aca = medio + mod(base - medio, lado) - lado * 0.5;
	vec3 a = textureLod(mata, aca * 0.5, 2.0).rgb;
	vec3 b = textureLod(mata, aca.yx * 0.071 + 0.3, 1.0).rgb;
	float manchas = textureLod(mata, aca * 0.017, 0.0).g * 0.55 + b.b * 0.45;
	tinte = cesped(aca, vec3(0.5 + 0.35 * (a.r - 0.5)), b, manchas, aca - CAMERA_POSITION_WORLD.xz);
	float lejos = distance(vec3(aca.x, 0.0, aca.y), CAMERA_POSITION_WORLD);
	float ve = smoothstep(lado * 0.5, lado * 0.32, length(aca - medio)) * smoothstep(13.0, 8.0, lejos);
	float tierra = smoothstep(0.02, -0.03, tinte.g - tinte.r); // en el barro no crece
	ve *= (1.0 - tierra) * step(-7.5, aca.y) * step(abs(aca.x), 37.0);
	vec3 q = mat3(MODEL_MATRIX) * VERTEX;
	float viento = sin(TIME * 1.7 + aca.x * 0.9 + aca.y * 0.6) * 0.006 * COLOR.r;
	float peinado = (step(0.25, abs(fract(aca.y / 11.0) - 0.5)) * 2.0 - 1.0) * 0.016 * COLOR.r;
	q.y *= alto * 1.3 * (0.65 + 0.7 * manchas);
	vec3 mundo = vec3(aca.x + q.x + viento, q.y * ve - 0.004, aca.y + q.z + peinado);
	if (ve < 0.03) mundo = vec3(0.0, -5.0, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(mundo, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	tinte *= mix(0.62, 1.34, COLOR.r * COLOR.r) * (0.86 + 0.28 * COLOR.g);
}
void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = tinte;
	ROUGHNESS = 1.0;
}
