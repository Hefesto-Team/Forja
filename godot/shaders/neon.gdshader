shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

uniform vec4 cor : source_color = vec4(1.0);
uniform float energia = 2.0;
uniform float parte = 1.0;
uniform float apagada = 0.08;

varying float giro;

void vertex() {
	giro = abs(atan(VERTEX.x, VERTEX.z)) / PI;
}

void fragment() {
	float e = giro <= parte + 0.001 ? energia : energia * apagada;
	vec3 c = cor.rgb * e;
	float m = max(c.r, max(c.g, c.b));
	ALBEDO = m > 1.0 ? c / m : c;
}
