shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_disabled;
// Cabeza. UV + UV2.x: punto en reposo de la cara promedio (así la pintura acompaña a cada cara y a cada gesto).
// UV2.y: 0 piel, 1 ojo (UV y UV2.x son el punto del globo), 2 dientes. COLOR.r: sombra de contacto.
uniform vec3 piel : source_color;
uniform vec3 pelo : source_color;
uniform vec3 iris : source_color = vec3(0.25, 0.14, 0.07);
uniform float cejas = 1.0;
uniform int barba; // 0 nada, 1 de dos días, 2 bigote, 3 candado, 4 tupida
uniform float rapado = 1.0; // cuánto se ve el pelo sobre el cuero cabelludo
uniform vec2 mirada;
global uniform vec4 contraluz_g;
uniform sampler2D pinta_a : filter_linear_mipmap, repeat_disable; // labios, cejas, párpados, puntitos
uniform sampler2D pinta_b : filter_linear_mipmap, repeat_disable; // zona de barba, bigote, candado

float hash(vec3 p) { return fract(sin(dot(p, vec3(41.7, 289.3, 113.1))) * 43758.5); }
float ruido(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z); }
float mancha(vec3 p, vec3 c, float r) { return smoothstep(r, 0.0, length(p - c)); }

void fragment() {
	vec3 tez = piel * vec3(1.0, 0.92, 0.86);
	vec3 p = vec3(UV, UV2.x);
	float ao = smoothstep(0.0, 0.95, COLOR.r);
	if (!FRONT_FACING) {
		ALBEDO = vec3(0.09, 0.02, 0.02); ROUGHNESS = 1.0; SPECULAR = 0.0; // adentro de la boca
	} else if (UV2.y > 1.5) {
		ALBEDO = vec3(0.86, 0.82, 0.74) * mix(0.35, 1.0, ao); ROUGHNESS = 0.25;
	} else if (UV2.y > 0.5) {
		vec3 d = normalize(p); vec3 m = normalize(vec3(mirada, 1.0));
		float r = length(d - m), ang = atan(d.y - m.y, d.x - m.x);
		vec3 c = mix(vec3(0.86, 0.84, 0.81), vec3(0.78, 0.52, 0.48), 0.35 * smoothstep(0.55, 1.1, length(d.xy)));
		vec3 ir = iris * (0.7 + 1.3 * smoothstep(0.42, 0.12, r)) * (0.82 + 0.3 * hash(vec3(floor(ang * 14.0), 1.0, 2.0)));
		c = mix(c, ir, smoothstep(0.455, 0.43, r)); c = mix(c, iris * 0.18, smoothstep(0.05, 0.0, abs(r - 0.435)) * 0.8);
		c = mix(c, vec3(0.012), smoothstep(0.19, 0.165, r));
		c *= mix(0.55, 1.0, smoothstep(0.62, 0.1, d.y)); // el párpado hace sombra
		c += vec3(0.9) * smoothstep(0.085, 0.05, length(d.xy - m.xy - vec2(0.16, 0.2)));
		ALBEDO = c; ROUGHNESS = 0.08; SPECULAR = 0.6;
	} else {
		float x = abs(p.x), frente = smoothstep(0.0, 0.03, p.z);
		vec2 q = vec2((p.x + 0.11) / 0.22, (0.16 - p.y) / 0.26);
		vec4 a = texture(pinta_a, q) * frente; vec3 b = texture(pinta_b, q).rgb * smoothstep(-0.02, 0.02, p.z);
		float claro = dot(tez, vec3(0.3, 0.5, 0.2));
		vec3 sangre = tez * vec3(1.0, 0.66, 0.6);
		vec3 c = tez;
		vec3 e = vec3(x, p.yz);
		c = mix(c, sangre, 0.26 * mancha(e, vec3(0.05, 0.004, 0.085), 0.045) + 0.24 * mancha(e, vec3(0.0, 0.004, 0.128), 0.026) + 0.4 * smoothstep(0.076, 0.09, x));
		c = mix(c, tez * vec3(0.78, 0.62, 0.62), 0.42 * mancha(e, vec3(0.026, 0.032, 0.105), 0.022) + 0.3 * a.b);
		c *= 0.97 + 0.02 * ruido(p * 150.0) + 0.05 * ruido(p * 620.0);
		vec3 labio = mix(tez * vec3(0.72, 0.5, 0.48), tez * vec3(0.9, 0.52, 0.5), smoothstep(0.15, 0.6, claro));
		c = mix(c, labio, a.r * 0.75);
		ROUGHNESS = mix(0.52, 0.36, a.r); SPECULAR = 0.4;
		// Línea de pestañas: el borde del párpado que queda pegado al ojo.
		c = mix(c, vec3(0.05, 0.03, 0.025), smoothstep(0.55, 0.95, a.b) * smoothstep(0.0345, 0.0, abs(e.y - 0.0492)) * step(0.0462, p.y) * 0.75);
		c = mix(c, pelo * 0.55, clamp(a.g * 1.35 * cejas, 0.0, 0.95));
		// Pelo al ras, con el nacimiento desparejo.
		float an = atan(x, p.z - 0.035);
		float l = 0.128; l = mix(l, 0.108, smoothstep(0.42, 0.72, an)); l = mix(l, 0.058, smoothstep(0.72, 1.22, an)); l = mix(l, 0.04, smoothstep(1.22, 1.45, an));
		l = mix(l, -0.012, smoothstep(1.62, 2.2, an)); l = mix(l, -0.034, smoothstep(2.2, 3.1, an));
		float cuero = smoothstep(-0.007, 0.008, p.y - l + (ruido(p * 260.0) - 0.5) * 0.009) * (1.0 - step(0.0735, x) * step(p.y, 0.056) * step(-0.03, p.z));
		c = mix(c, mix(tez, pelo, 0.88) * (0.75 + 0.5 * ruido(p * 900.0)), cuero * rapado);
		if (barba > 0) {
			float d = barba == 1 ? max(b.r, b.g) * 0.5 : (barba == 2 ? b.g * 0.9 : (barba == 3 ? b.b * 0.85 : max(b.r, b.g) * 0.88));
			c = mix(c, mix(tez, pelo, 0.9) * (0.7 + 0.5 * a.a), d * (0.55 + 0.45 * a.a) * (1.0 - a.r));
		}
		float borde = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
		ALBEDO = c * mix(vec3(0.3, 0.2, 0.2), vec3(1.0), ao) + borde * 0.04;
		float cielo = clamp(dot(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz) * 0.6 + 0.4, 0.0, 1.0);
		EMISSION = (c * 0.5 + 0.04) * contraluz_g.rgb * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6) * cielo * ao;
	}
}
