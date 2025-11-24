shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture;

// --- BASE CONTROLS ---
uniform float exposure    : hint_range(0.5, 3.0) = 1.15;
uniform float contrast    : hint_range(0.5, 3.0) = 1.25;
uniform float saturation  : hint_range(0.0, 2.5) = 0.85;

// --- PIXELATION ---
uniform bool enable_pixelate = true;
uniform float pixel_factor : hint_range(1.0, 8.0) = 2.0;

// --- POSTERIZATION ---
uniform bool enable_posterize = true;
uniform float color_levels    : hint_range(2.0, 20.0) = 8.0;
uniform float dither_strength : hint_range(0.0, 1.0) = 0.35;

// --- CHROMATIC ABBERATION ---
uniform float chrom_aberration : hint_range(0.0, 2.0) = 0.35;

// --- VIGNETTE ---
uniform float vignette_strength : hint_range(0.0, 3.0) = 1.25;

// --- GRAIN ---
uniform float grain_strength : hint_range(0.0, 2.0) = 0.25;

// --- COLOR TINT ---
uniform vec3  tint_color = vec3(0.95, 1.03, 0.9);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.15;

// --- VIEWPORT OVERRIDE ---
uniform vec2 viewport_size_override = vec2(0.0);

// =========================================================
// ============ HYPERPROCESSED BRUTAL REALISM ==============
// =========================================================

// --- EXTREME SHARPENING / RINGING ---
uniform bool  enable_fried_sharpen = true;
uniform float sharpen_strength     : hint_range(0.0, 4.0) = 1.75;
uniform float halo_strength        : hint_range(0.0, 2.0) = 0.8;

// --- LOCAL MICROCONTRAST (Clarity) ---
uniform bool  enable_microcontrast = true;
uniform float microcontrast_amount : hint_range(0.0, 3.0) = 1.2;

// --- BLACK CRUSH / HIGHLIGHT CLIP ---
uniform float black_crush   : hint_range(0.0, 0.5) = 0.08;
uniform float white_clip    : hint_range(1.0, 2.0) = 1.15;

// --- SHADOW NOISE CRAWL / COMPRESSION NOISE ---
uniform float shadow_noise_strength : hint_range(0.0, 2.0) = 0.35;

// =========================================================
// ===================== HELPERS ===========================
// =========================================================

float luma(vec3 c){ return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

float bayer4x4(vec2 p){
    int x = int(mod(p.x, 4.0));
    int y = int(mod(p.y, 4.0));
    int m[16] = int[16](
        0,8,2,10, 12,4,14,6, 3,11,1,9, 15,7,13,5
    );
    return (float(m[y*4+x]) + 0.5) / 16.0;
}

vec3 to_hsv(vec3 c){
    float cmax=max(c.r,max(c.g,c.b));
    float cmin=min(c.r,min(c.g,c.b));
    float d=cmax-cmin;
    float h=0.0;
    if(d>1e-5){
        if(cmax==c.r)h=mod((c.g-c.b)/d,6.0);
        else if(cmax==c.g)h=(c.b-c.r)/d+2.0;
        else h=(c.r-c.g)/d+4.0;
        h/=6.0;
        if(h<0.0)h+=1.0;
    }
    float s=cmax <=1e-5?0.0:d/cmax;
    float v=cmax;
    return vec3(h,s,v);
}

vec3 to_rgb(vec3 hsv){
    float h=hsv.x*6.0;
    float s=hsv.y;
    float v=hsv.z;
    int i=int(floor(h));
    float f=h-float(i);
    float p=v*(1.0-s);
    float q=v*(1.0-s*f);
    float t=v*(1.0-s*(1.0-f));
    if(i==0)return vec3(v,t,p);
    if(i==1)return vec3(q,v,p);
    if(i==2)return vec3(p,v,t);
    if(i==3)return vec3(p,q,v);
    if(i==4)return vec3(t,p,v);
    return vec3(v,p,q);
}

vec3 adjust_cs(vec3 c,float con,float sat){
    c=(c-0.5)*con+0.5;
    vec3 hsv=to_hsv(c);
    hsv.y *= sat;
    return clamp(to_rgb(hsv),0.0,1.0);
}

// =========================================================
// ========================= MAIN ==========================
// =========================================================

void fragment(){
    vec2 uv = SCREEN_UV;
    vec2 px = SCREEN_PIXEL_SIZE;

    if (viewport_size_override.x > 0.0)
        px = 1.0 / viewport_size_override;

    // --- PIXELATE ---
    if (enable_pixelate){
        vec2 step_uv = px * pixel_factor;
        uv = floor(uv/step_uv)*step_uv + step_uv*0.5;
    }

    // --- CHROMATIC ABERRATION ---
    vec2 center = vec2(0.5);
    vec2 dir = uv - center;
    float dist = length(dir);
    float ca = chrom_aberration * dist * dist;

    vec3 col;
    col.r = texture(screen_tex, uv + dir * ca ).r;
    col.g = texture(screen_tex, uv           ).g;
    col.b = texture(screen_tex, uv - dir * ca ).b;

    // --- EXPOSURE ---
    col *= exposure;

    // --- HYPERREAL BLACK/WHITE CURVE ---
    col = clamp((col - black_crush) * white_clip, 0.0, 1.0);

    // =====================================================
    // ======== EXTREME SHARPEN + HALOING (FRIED) ==========
    // =====================================================
    if (enable_fried_sharpen){
        vec3 orig = col;

        vec3 north = texture(screen_tex, uv + vec2(0.0, -px.y)).rgb;
        vec3 south = texture(screen_tex, uv + vec2(0.0,  px.y)).rgb;
        vec3 east  = texture(screen_tex, uv + vec2( px.x, 0.0)).rgb;
        vec3 west  = texture(screen_tex, uv + vec2(-px.x, 0.0)).rgb;

        vec3 lap = (north + south + east + west - 4.0 * orig);

        vec3 sharpened = orig + lap * sharpen_strength;

        // Halo / ringing overshoot
        sharpened += lap * halo_strength * 0.5;

        col = mix(orig, sharpened, 1.0);
    }

    // =====================================================
    // ================ MICROCONTRAST =======================
    // =====================================================
    if (enable_microcontrast){
        vec3 blur = texture(screen_tex, uv + vec2(px.x,0)).rgb;
        blur += texture(screen_tex, uv + vec2(-px.x,0)).rgb;
        blur += texture(screen_tex, uv + vec2(0,px.y)).rgb;
        blur += texture(screen_tex, uv + vec2(0,-px.y)).rgb;
        blur *= 0.25;

        vec3 detail = col - blur;

        col += detail * microcontrast_amount;
    }

    // =====================================================
    // ================ TINT ===============================
    // =====================================================
    col = mix(col, col * tint_color, tint_strength);

    // =====================================================
    // ============== POSTERIZE + DITHER ===================
    // =====================================================
    if (enable_posterize){
        vec2 id = floor(uv/px);
        float b = bayer4x4(id);
        vec3 q = floor(col * color_levels + b * dither_strength);
        col = q / (color_levels - 1.0);
    }

    // =====================================================
    // ============ CONTRAST / SATURATION ===================
    // =====================================================
    col = adjust_cs(col, contrast, saturation);

    // =====================================================
    // ================ VIGNETTE ============================
    // =====================================================
    float vign = smoothstep(0.4, 0.9, dist);
    col *= 1.0 - vign * vignette_strength;

    // =====================================================
    // =============== SHADOW NOISE CRAWL ===================
    // =====================================================
    float lm = luma(col);
    if (lm < 0.2){
        float n = fract(sin(dot(floor(uv/px), vec2(12.9898,78.233)) + TIME * 77.0) * 43758.5453);
        col += (n - 0.5) * shadow_noise_strength * (0.2 - lm);
    }

    // =====================================================
    // =================== GRAIN ============================
    // =====================================================
    float nn = fract(sin(dot(floor(uv/px), vec2(12.9898,78.233)) + TIME * 37.0) * 43758.5453);
    col += (nn - 0.5) * (px.x + px.y) * 2.0 * grain_strength;

    COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
