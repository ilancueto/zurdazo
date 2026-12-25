shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
uniform vec3 tono : source_color;
uniform float mecha = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.7, 289.3))) * 43758.5); }
void fragment() {
	vec3 p = vec3(UV, UV2.x);
	float a = atan(p.x, p.z);
	float h = hash(vec2(floor(a * 46.0), 1.0)) * 0.5 + hash(vec2(floor(a * 17.0), 3.0)) * 0.5;
	ALBEDO = tono * mix(1.0, 0.72 + 0.56 * h, mecha) * mix(vec3(0.4), vec3(1.0), COLOR.r) + 0.012;
	ROUGHNESS = 0.52;
	SPECULAR = 0.4;
}
