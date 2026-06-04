shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform sampler2D tv_texture : source_color;

// CRT settings
uniform float curvature = 0.2;
uniform float scanline_strength = 0.08;
uniform float vignette_strength = 0.4;
uniform float glow_strength = 2.5;
uniform float pixel_size : hint_range(1.0, 64.0) = 1.0;

// Hologram settings
uniform float transparency : hint_range(0.0, 1.0) = 0.85;
uniform float hologram_strength : hint_range(0.0, 1.0) = 0.5;

void fragment() {
    vec2 uv = UV * 2.0 - 1.0;

    // --- Barrel distortion ---
    float r = length(uv);
    uv *= (1.0 + curvature * r * r);
    uv = (uv + 1.0) * 0.5;

    // Outside screen bounds
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
        ALBEDO = vec3(0.0);
        EMISSION = vec3(0.0);
        ALPHA = 0.0;
    }

    // --- Pixelation ---
    if (pixel_size > 1.0) {
        vec2 res = vec2(textureSize(tv_texture, 0));
        vec2 px = (1.0 / res) * pixel_size;
        uv = floor(uv / px) * px + px * 0.5;
    }

    // --- Sample feed ---
    vec3 col = texture(tv_texture, uv).rgb;

    // --- Scanlines ---
    float scan = sin(uv.y * 800.0);
    col *= 1.0 - scanline_strength * (0.5 * (scan + 1.0));

    // --- RGB offset / chromatic aberration ---
    float offset = 0.0015;
    col.r = texture(tv_texture, uv + vec2(offset, 0.0)).r;
    col.b = texture(tv_texture, uv - vec2(offset, 0.0)).b;

    // --- Vignette ---
    float dist = distance(uv, vec2(0.5));
    col *= 1.0 - vignette_strength * dist;

    // --- Hologram effect ---
    vec3 hologram_col = col * glow_strength;

    ALBEDO = mix(col, hologram_col, hologram_strength);
    EMISSION = hologram_col * hologram_strength;
    ALPHA = transparency;
}