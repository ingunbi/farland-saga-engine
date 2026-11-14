shader_type canvas_item;
uniform sampler2D effect_palette : filter_nearest, repeat_disable;
void fragment() {
    float index = floor(texture(TEXTURE, UV).r * 255.0 + 0.5) - 32.0;
    COLOR = texture(effect_palette, vec2((clamp(index, 0.0, 111.0) + 0.5) / 112.0, 0.5));
}
