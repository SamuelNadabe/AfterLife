shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

// Centro da visão (normalmente 0.5, 0.5, mas pode ser atualizado via script para seguir o player)
uniform vec2 player_screen_pos = vec2(0.5, 0.5); 

// Controle do tamanho da visão
uniform float vision_radius : hint_range(0.0, 2.0) = 0.8; 
uniform float softness : hint_range(0.01, 1.0) = 0.5; // Suavidade da borda da sombra

// Cor da escuridão (preto puro para esconder tudo)
uniform vec3 shadow_color : source_color = vec3(0.0, 0.0, 0.0);
uniform float shadow_opacity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
    // Lê a cor real do jogo
    vec3 color = texture(screen_texture, SCREEN_UV).rgb;
    
    // Calcula a distância do pixel atual até o jogador
    // O aspect ratio precisa ser corrigido se a tela não for quadrada, 
    // mas para simplificar usamos a distância UV direta
    float dist = distance(SCREEN_UV, player_screen_pos);
    
    // Cria um círculo suave
    float mask = smoothstep(vision_radius - softness, vision_radius, dist);
    
    // Mistura a cor do jogo com a escuridão baseada na máscara
    vec3 final_color = mix(color, shadow_color, mask * shadow_opacity);
    
    COLOR.rgb = final_color;
    COLOR.a = 1.0;
}