shader_type spatial;
render_mode specular_disabled;

uniform sampler2D albedo_texture : source_color, filter_nearest;
uniform float ao_strength : hint_range(0.0, 1.0) = 0.85;
uniform vec3 ao_shadow_tint : source_color = vec3(0.35, 0.38, 0.5);

// Pixels por bloco do dither (16, 32, 64...)
uniform float pixels_per_block : hint_range(4.0, 128.0, 1.0) = 32.0;

varying vec3 w_pos;
varying vec3 w_nor;

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0
);

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_nor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float occlusion = mix(1.0, COLOR.r * COLOR.r, ao_strength);
	vec3 shade = mix(ao_shadow_tint, vec3(1.0), occlusion) * occlusion;
	ALBEDO = texture(albedo_texture, UV).rgb * shade;
}

void light() {
	// Entra um pouco para dentro da face, evitando tremor na coordenada do plano
	vec3 p = floor((w_pos - w_nor * (0.5 / pixels_per_block)) * pixels_per_block);

	// Escolhe os 2 eixos da face
	vec3 n = abs(w_nor);
	vec2 c = n.y > 0.5 ? p.xz : (n.x > 0.5 ? p.zy : p.xy);

	int i = int(mod(c.x, 4.0)) + 4 * int(mod(c.y, 4.0));
	float threshold = (BAYER[i] + 0.5) / 16.0;

	float att = step(threshold, ATTENUATION);
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ndl * att / PI;
}