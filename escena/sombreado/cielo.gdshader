shader_type sky;
uniform vec3 alto : source_color; uniform vec3 bajo : source_color; uniform vec3 nube : source_color; uniform vec3 sombra : source_color;
uniform float cubierto = 0.5; uniform float noche;
uniform sampler2D humo : filter_linear_mipmap, repeat_enable;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.7, 289.3))) * 43758.5); }
void sky() {
	float y = max(EYEDIR.y, 0.0);
	vec3 c = mix(bajo, alto, pow(y, 0.52));
	if (LIGHT0_ENABLED) {
		float s = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		c += LIGHT0_COLOR * (pow(s, 6.0) * 0.16 + pow(s, 60.0) * 0.35) * (1.0 - noche);
	}
	if (noche > 0.5) {
		vec2 q = EYEDIR.xz / (y + 0.4) * 150.0;
		c += vec3(0.7) * step(0.988, hash(floor(q))) * smoothstep(0.45, 0.1, length(fract(q) - 0.5)) * smoothstep(0.25, 0.7, y);
	}
	vec2 u = EYEDIR.xz / (y + 0.16) * 0.115;
	float n = texture(humo, u).r * 0.68 + texture(humo, u * 2.7 + 0.4).r * 0.32;
	float d = smoothstep(1.0 - cubierto, 1.0 - cubierto + 0.24, n) * smoothstep(0.01, 0.16, y);
#ifdef LIVIANO
	float l = d * 0.6;
#else
	float l = smoothstep(1.0 - cubierto, 1.0 - cubierto + 0.5, texture(humo, u + vec2(0.012, -0.012)).r * 0.68 + texture(humo, u * 2.7 + 0.43).r * 0.32);
#endif
	c = mix(c, mix(nube, sombra, l), d * 0.85);
	COLOR = c;
}
