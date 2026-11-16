shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_disabled;

group_uniforms Textura;
uniform sampler2D textura_albedo : source_color, filter_nearest;
// Quantos tiles (blocos) o atlas tem em X e Y. Ex.: atlas 256x256 com tiles 16x16 -> (16, 16)
uniform vec2 tiles_no_atlas = vec2(16.0, 16.0);
uniform bool usar_ao_do_mesher = true;

group_uniforms Parametros_Snap;
// Pixels de luz por bloco. 16 = segue a textura 16x16. 1 = sombra do bloco inteiro.
uniform float pixels_luz_por_bloco : hint_range(1.0, 128.0, 1.0) = 16.0;
// Distância máxima (em pixels de tela) da extrapolação. Evita artefatos com texels grandes.
uniform float limite_extrapolacao : hint_range(0.5, 8.0, 0.1) = 2.0;

group_uniforms Parametros_Sombra_e_Luz;
uniform float limite_sombra : hint_range(0.0, 1.0, 0.01) = 0.5;
// 0.0 = sombra dura. Valores maiores criam um degradê.
uniform float suavidade_sombra : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform vec3 cor_sombra : source_color = vec3(0.15, 0.18, 0.22);
uniform float multiplicador_luz : hint_range(0.0, 5.0, 0.1) = 1.0;

void fragment() {
	vec3 albedo = texture(textura_albedo, UV).rgb;
	if (usar_ao_do_mesher) {
		albedo *= COLOR.rgb;
	}
	ALBEDO = albedo;
	ROUGHNESS = 1.0;
	// Cor da sombra entra UMA vez (ambiente), independente do número de luzes
	EMISSION = albedo * cor_sombra;
}

// Deslocamento, em pixels de tela, até o centro do texel da grade de luz
vec2 delta_ate_centro(vec2 uv, vec2 resolucao, float limite) {
	vec2 centro = (floor(uv * resolucao) + 0.5) / resolucao;
	vec2 off = centro - uv;

	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	float det = dx.x * dy.y - dx.y * dy.x;
	if (abs(det) < 1e-12) {
		return vec2(0.0);
	}
	// Resolve [dx dy] * s = off
	vec2 s = vec2(
		dy.y * off.x - dy.x * off.y,
		dx.x * off.y - dx.y * off.x
	) / det;
	return clamp(s, vec2(-limite), vec2(limite));
}

float extrapola(float v, vec2 delta) {
	return v + dFdx(v) * delta.x + dFdy(v) * delta.y;
}

void light() {
	vec2 resolucao = tiles_no_atlas * pixels_luz_por_bloco;
	vec2 delta = delta_ate_centro(UV, resolucao, limite_extrapolacao);

	float sombra = clamp(extrapola(ATTENUATION, delta), 0.0, 1.0);
	float ndl = clamp(extrapola(max(0.0, dot(NORMAL, LIGHT)), delta), 0.0, 1.0);

	float intensidade = sombra * ndl;

	float corte = smoothstep(
		limite_sombra - suavidade_sombra * 0.5,
		limite_sombra + suavidade_sombra * 0.5 + 0.0001,
		intensidade
	);

	// Mantém o resultado original: na luz = LIGHT_COLOR, na sombra = cor_sombra (via EMISSION)
	vec3 luz = max(LIGHT_COLOR * multiplicador_luz - cor_sombra, vec3(0.0));
	DIFFUSE_LIGHT += luz * corte;
}