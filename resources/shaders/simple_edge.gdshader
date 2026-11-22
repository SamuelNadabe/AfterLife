shader_type spatial;

render_mode depth_draw_opaque, cull_back, specular_disabled;

global uniform vec3 player_position;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;

uniform float reveal_radius = 3.0;                       // raio do volume em volta do jogador
uniform float edge_width : hint_range(0.0, 3.0) = 0.8;   // largura da borda pontilhada
uniform float y_scale : hint_range(0.1, 4.0) = 1.0;      // >1 achata o volume (menos alcance vertical)
uniform float dither_size : hint_range(1.0, 4.0) = 2.0;  // tamanho do ponto do dither (px)

varying vec3 world_pos;

// Bayer 4x4 procedural (sem array, seguro para WebGL2)
float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x * 0.5 + a.y * a.y * 0.75);
}

float bayer4(vec2 a) {
	return bayer2(0.5 * a) * 0.25 + bayer2(a);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Distância do pixel (na superfície) até o jogador
	vec3 d = world_pos - player_position;
	d.y *= y_scale;
	float dist = length(d);

	// 1 no centro, 0 na borda do raio
	float visibility = 1.0 - smoothstep(reveal_radius - edge_width, reveal_radius, dist);

	// Dither: na borda, o limiar do Bayer decide pixel a pixel
	float threshold = bayer4(FRAGCOORD.xy / dither_size) + 0.03125;
	if (visibility < threshold) {
		discard;
	}

	ALBEDO = texture(albedo_tex, UV).rgb;
	ROUGHNESS = 1.0;
}