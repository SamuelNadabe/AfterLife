shader_type spatial;
// Usa cull_disabled para renderizar os dois lados do mato
// diffuse_toon ativa uma base de cel shading interna (embora faremos a nossa no light())
render_mode cull_disabled, depth_draw_opaque, specular_disabled;

// --- TEXTURAS ---
uniform sampler2D albedo_texture : source_color, filter_nearest; 
uniform sampler2D noise_texture : repeat_enable; // Ruído para variação de cor e nuvens

// --- CORES ---
uniform vec3 color_base : source_color = vec3(0.2, 0.4, 0.15);
uniform vec3 color_accent : source_color = vec3(0.3, 0.5, 0.2);

// --- ANIMAÇÃO E VENTO (Stepped Framerate) ---
uniform float fps = 12.0; // Taxa de quadros do mato para efeito Pixel Art
uniform float wind_speed = 2.0;
uniform float wind_strength = 0.15;

// --- INTERAÇÃO COM PERSONAGEM ---
// O ideal é passar essa posição por script usando: 
// material.set_shader_parameter("player_pos", player.global_position)
uniform vec3 player_pos;
uniform float interact_radius = 1.0;
uniform float interact_strength = 0.4;

// --- NUVENS ---
uniform vec2 cloud_direction = vec2(1.0, 1.0);
uniform float cloud_speed = 0.02;
uniform float cloud_shadow_intensity = 0.4;

void vertex() {
    // 1. STEPPED FRAMERATE: Transforma o tempo contínuo num tempo "travado" a X frames por segundo
    float stepped_time = floor(TIME * fps) / fps;

    // Pega a posição global do vértice no mundo (Godot 4)
    vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    
    // Fator de movimento: 1.0 no topo da textura, 0.0 na base (presa no chão)
    float sway = 1.0 - UV.y;

    // 2. VENTO ORGÂNICO (Animation)
    float wind = sin(stepped_time * wind_speed + world_pos.x + world_pos.z);
    VERTEX.x += wind * wind_strength * sway;
    VERTEX.z += wind * wind_strength * sway;

    // 3. DESLOCAMENTO PELO PERSONAGEM (Character Displacement)
    float dist_to_player = distance(world_pos, player_pos);
    if (dist_to_player < interact_radius) {
        // Direção oposta ao jogador
        vec3 push_dir = normalize(world_pos - player_pos);
        // Força diminui suavemente até a borda do raio
        float push_force = (1.0 - (dist_to_player / interact_radius)) * interact_strength;
        VERTEX.x += push_dir.x * push_force * sway;
        VERTEX.z += push_dir.z * push_force * sway;
    }
    
    // 4. LIGHT_VERTEX (Fake Perspective / Correção de Normal)
    // Força a normal (ângulo que recebe luz) de cada folha de grama a apontar estritamente para cima.
    // Isso evita que um lado da grama fique claro e o outro preto.
    NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
    // filter_nearest já foi definido na declaração do sampler2D para o look Pixel Art
    vec4 tex_color = texture(albedo_texture, UV);
    
    // Transforma a transparência num corte exato (Alpha Scissor)
    ALPHA = tex_color.a;
    ALPHA_SCISSOR_THRESHOLD = 0.5;
    
    // Recupera a posição global no fragment shader
    vec3 world_pos = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;

    // 5. HETEROGENEIDADE E ACENTOS
    // Usa uma textura de ruído escalonada no mundo para misturar as duas cores de grama
    float color_noise = texture(noise_texture, world_pos.xz * 0.1).r;
    vec3 final_color = mix(color_base, color_accent, color_noise);
    
    // 6. NUVENS (Clouds)
    // Recalcula o tempo em steps para a sombra da nuvem também ficar travada em baixo FPS
    float stepped_time = floor(TIME * fps) / fps;
    vec2 cloud_uv = (world_pos.xz * 0.02) + (normalize(cloud_direction) * stepped_time * cloud_speed);
    
    // Usa a textura de ruído (ou outra específica para nuvens) para desenhar sombras grandes
    float cloud_noise = texture(noise_texture, cloud_uv).r;
    
    // Se o ruído for alto, escurece a grama (multiplica a cor pelo inverso da intensidade)
    float shadow_mask = smoothstep(0.4, 0.6, cloud_noise); // Suaviza a borda da nuvem
    final_color = mix(final_color, final_color * (1.0 - cloud_shadow_intensity), shadow_mask);

    // Multiplica pela cor original (necessário caso sua textura não seja apenas branca)
    ALBEDO = final_color * tex_color.rgb;
}

void light() {
    // 7. HYBRID TOON SHADING
    // Calcula como a luz direcional atinge a superfície (que nós forçamos a apontar para cima)
    float NdotL = dot(NORMAL, LIGHT) * ATTENUATION;
    
    // Cria "degraus" duros na iluminação
    // Se estiver na luz (NdotL > 0.1), recebe brilho total. Se não, fica escurecido.
    float light_band = NdotL > 0.1 ? 1.0 : 0.3;
    
    DIFFUSE_LIGHT += clamp(light_band * LIGHT_COLOR, 0.0, 1.0) * ALBEDO;
}