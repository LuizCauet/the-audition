shader_type spatial;

uniform sampler2D tv_texture : source_color; // the camera feed (ViewportTexture)
uniform float curvature = 0.2;  // how curved the screen is
uniform float scanline_strength = 0.08;
uniform float vignette_strength = 0.4;
uniform float glow_strength = 1.5;
uniform float pixel_size : hint_range(1.0, 64.0) = 1.0; // 1 = full res, higher = more pixelated

void fragment() {
    vec2 uv = UV * 2.0 - 1.0; // map UV from [0,1] → [-1,1]

    // --- Barrel distortion for CRT curve ---
    float r = length(uv);
    uv = uv * (1.0 + curvature * r * r);
    uv = (uv + 1.0) * 0.5; // back to [0,1]

    // If outside screen bounds, make black
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
        ALBEDO = vec3(0.0);
        EMISSION = vec3(0.0);
    }

    // --- Pixelation ---
    if (pixel_size > 1.0) {
        vec2 res = vec2(textureSize(tv_texture, 0));
        vec2 px = 1.0 / res * pixel_size;        // size of one “block”
        uv = floor(uv / px) * px + px * 0.5;    // snap UV to block center
    }

    // --- Sample feed ---
    vec3 col = texture(tv_texture, uv).rgb;

    // --- Scanlines ---
    float scan = sin(uv.y * 800.0); // adjust 800 for density
    col *= 1.0 - scanline_strength * (0.5 * (scan + 1.0));

    // --- Subtle RGB offset ---
    float offset = 0.0015;
    float rCol = texture(tv_texture, uv + vec2(offset, 0.0)).r;
    float bCol = texture(tv_texture, uv - vec2(offset, 0.0)).b;
    col.r = rCol;
    col.b = bCol;

    // --- Vignette (darken edges) ---
    float dist = distance(uv, vec2(0.5));
    col *= 1.0 - vignette_strength * dist;

    // --- Glow / emission ---
    EMISSION = col * glow_strength;
    ALBEDO = col;
}
