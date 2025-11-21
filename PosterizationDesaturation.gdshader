shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float SCREEN_WIDTH : hint_range(1, 1920) = 320;

uniform float RED_COMPONENT : hint_range(1, 256) = 8.0;
uniform float GREEN_COMPONENT : hint_range(1, 256) = 8.0;
uniform float BLUE_COMPONENT : hint_range(1, 256) = 8.0;

// New: how much to desaturate (0.0 = original, 1.0 = grayscale)
uniform float DESATURATION : hint_range(0.0, 1.0) = 0.6;

// New: optional contrast (1.0 = normal)
uniform float CONTRAST : hint_range(0.5, 2.0) = 0.85;

void fragment() {
    vec2 size = SCREEN_WIDTH * SCREEN_PIXEL_SIZE.xy / SCREEN_PIXEL_SIZE.x;
    vec2 coor = floor(UV * size);
    vec2 uv = FRAGCOORD.xy / (1.0 / SCREEN_PIXEL_SIZE).xy;

    vec3 col = texture(SCREEN_TEXTURE, uv).rgb;

    // -------------------------
    // 1. DESATURATION PASS
    // -------------------------
    float gray = dot(col, vec3(0.299, 0.587, 0.114));
    col = mix(col, vec3(gray), DESATURATION);

    // -------------------------
    // 2. CONTRAST REDUCTION
    // -------------------------
    col = (col - 0.5) * CONTRAST + 0.5;

    // -------------------------
    // 3. BIT DEPTH REDUCTION
    // -------------------------
    col.r = floor(col.r * RED_COMPONENT) / RED_COMPONENT;
    col.g = floor(col.g * GREEN_COMPONENT) / GREEN_COMPONENT;
    col.b = floor(col.b * BLUE_COMPONENT) / BLUE_COMPONENT;

    COLOR = vec4(col, 1.0);
}
