shader_type canvas_item;

// Permite pegar o que está renderizado atrás do ColorRect
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;

// Define o tamanho de cada "bloco" de pixel (quanto maior, mais pixelado fica)
uniform float pixel_size : hint_range(1.0, 32.0, 1.0) = 4.0;

void fragment() {
    // Obtém o tamanho da tela em pixels
    vec2 screen_size = 1.0 / SCREEN_PIXEL_SIZE;
    
    // Reduz a resolução da coordenada UV com base no tamanho do pixel desejado
    vec2 quantized_uv = floor(SCREEN_UV * screen_size / pixel_size) * pixel_size / screen_size;
    
    // Amostra a textura da tela usando as coordenadas pixeladas
    vec4 color = texture(SCREEN_TEXTURE, quantized_uv);
    
    COLOR = color;
}