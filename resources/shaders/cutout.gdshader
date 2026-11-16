shader_type spatial;

// 1. ALTERADO: cull_disabled diz à Godot para desenhar o lado de dentro das faces
render_mode depth_draw_always, cull_disabled;

// Posições globais atualizadas via script
global uniform vec3 player_position;
global uniform vec3 camera_position;

// ==========================================
// PROPRIEDADES DO MATERIAL PBR
// ==========================================
uniform vec4 base_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_tex : source_color, filter_nearest;
uniform float roughness : hint_range(0.0, 1.0) = 0.8;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;

// ==========================================
// CONFIGURAÇÕES VISUAIS DOS "BURACOS"
// ==========================================
group_uniforms Dithering_Visuals;
uniform vec3 hole_color : source_color = vec3(0.0, 0.0, 0.0);
uniform float hole_blend : hint_range(0.0, 1.0) = 0.6; 
uniform int pixel_spacing : hint_range(1, 10) = 2; 

// ==========================================
// REGRAS DE OCLUSÃO E CULLING
// ==========================================
group_uniforms Occlusion_Rules;
uniform bool enable_occlusion = true;
uniform float min_cull_height = 0.4;
uniform float global_slice_height : hint_range(1.0, 50.0) = 8.0;

uniform float proj_start_factor : hint_range(0.0, 1.0) = 0.0;
uniform float proj_end_factor : hint_range(0.0, 2.0) = 0.95;

varying flat float is_hidden;

void vertex() {
	is_hidden = 0.0;

	if (enable_occlusion && !isnan(player_position.x) && !isnan(camera_position.x)) {
		
		vec3 inward_vertex = VERTEX - NORMAL * 0.1;
		vec3 voxel_center_local = floor(inward_vertex) + vec3(0.5);
		vec3 world_pos = (MODEL_MATRIX * vec4(voxel_center_local, 1.0)).xyz;

		if (world_pos.y > player_position.y + global_slice_height) {
			is_hidden = 2.0; 
		}
		else if (world_pos.y > player_position.y + min_cull_height) {
			vec3 cam_to_player = player_position - camera_position;
			float dist_sq = dot(cam_to_player, cam_to_player);

			if (dist_sq > 0.0001) {
				float proj = dot(world_pos - camera_position, cam_to_player);

				if (proj > dist_sq * proj_start_factor && proj < dist_sq * proj_end_factor) {
					is_hidden = 1.0; 
				}
			}
		}
	}
}

void fragment() {
	bool is_hole = false;

	// 2. VOLTA A DESCARTAR: Faz os blocos muito altos desaparecerem
	if (is_hidden > 1.5) {
		discard;
	}
	else if (is_hidden > 0.5) {
		ivec2 screen_pos = ivec2(FRAGCOORD.xy);
		
		if (screen_pos.x % pixel_spacing != 0 || screen_pos.y % pixel_spacing != 0) {
			is_hole = true; 
		}
		SPECULAR = 0.0; 
	}

	// 3. O TRUQUE DO PREENCHIMENTO: 
	// FRONT_FACING identifica se estamos a olhar para o lado de dentro do modelo.
	if (!FRONT_FACING) {
		ALBEDO = vec3(0.0, 0.0, 0.0); // Pinta as paredes internas de preto
		SPECULAR = 0.0;
		ROUGHNESS = 1.0;
	} 
	else {
		// Renderiza a parte externa do bloco normalmente
		vec4 tex_color = texture(albedo_tex, UV);
		vec3 voxel_color = tex_color.rgb * COLOR.rgb * base_color.rgb;

		if (is_hole) {
			ALBEDO = mix(voxel_color, hole_color, hole_blend);
		} else {
			ALBEDO = voxel_color;
		}
		
		ROUGHNESS = roughness;
		METALLIC = metallic;
	}
}