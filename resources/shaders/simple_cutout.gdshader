shader_type spatial;

render_mode depth_draw_always, cull_back, specular_disabled;

global uniform vec3 player_position;
global uniform vec3 camera_position;

uniform sampler2D albedo_tex : source_color;
uniform float min_cull_height = 0.4;
uniform bool enable_occlusion = true;

group_uniforms Occlusion;
uniform float proj_start_factor : hint_range(0.0, 1.0) = 0.0;
uniform float proj_end_factor : hint_range(0.0, 2.0) = 0.95;

varying flat float is_hidden;

void vertex() {
	is_hidden = 0.0;

	// Integrado no if para evitar o uso de 'return'
	if (enable_occlusion && !isnan(player_position.x) && !isnan(camera_position.x)) {
		vec3 cell_pivot = MODEL_MATRIX[3].xyz;

		if (cell_pivot.y > player_position.y + min_cull_height) {
			vec3 cam_to_player = player_position - camera_position;
			float dist_sq = dot(cam_to_player, cam_to_player);

			if (dist_sq > 0.0001) {
				float proj = dot(cell_pivot - camera_position, cam_to_player);

				if (proj > dist_sq * proj_start_factor && proj < dist_sq * proj_end_factor) {
					is_hidden = 1.0;
				}
			}
		}
	}
}

void fragment() {
	if (is_hidden > 0.5 && !IN_SHADOW_PASS) {
		discard;
	}

	ALBEDO = texture(albedo_tex, UV).rgb;
}