shader_type canvas_item;

uniform float contrast : hint_range(0.5, 3.0) = 1.8;
uniform float sharpness : hint_range(0.0, 4.0) = 2.0;
uniform float saturation : hint_range(0.0, 2.0) = 0.9;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture;

void fragment() {
    vec2 uv = SCREEN_UV;

    // Sharpen kernel
    float k = sharpness;
    vec3 col = texture(SCREEN_TEXTURE, uv).rgb;
    vec3 bl = texture(SCREEN_TEXTURE, uv + vec2(-1.0/1024.0, 0)).rgb;
    vec3 br = texture(SCREEN_TEXTURE, uv + vec2(1.0/1024.0, 0)).rgb;
    vec3 bu = texture(SCREEN_TEXTURE, uv + vec2(0, 1.0/1024.0)).rgb;
    vec3 bd = texture(SCREEN_TEXTURE, uv + vec2(0, -1.0/1024.0)).rgb;

    vec3 sharp = (col * (1.0 + 4.0*k)) - (bl + br + bu + bd) * k;

    // Contrast
    sharp = (sharp - 0.5) * contrast + 0.5;

    // Saturation adjust
    float l = dot(sharp, vec3(0.299, 0.587, 0.114));
    sharp = mix(vec3(l), sharp, saturation);

    COLOR = vec4(clamp(sharp, 0.0, 1.0), 1.0);
}
