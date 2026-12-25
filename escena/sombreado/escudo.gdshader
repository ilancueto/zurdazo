shader_type canvas_item;
#include "res://escena/sombreado/escudo.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, 2.24);
	COLOR = escudo(q, max(fwidth(q.x), 1e-4));
}
