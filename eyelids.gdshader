shader_type canvas_item;

uniform float openness : hint_range(0.0, 1.0) = 0.0;
uniform float softness : hint_range(0.0, 0.1) = 0.03;
uniform float curve_amount : hint_range(0.0, 0.3) = 0.15;

void fragment() {
    vec2 uv = UV;
    
    float curve = sin(uv.x * 3.14159) * curve_amount;
    
    float top_edge = 0.5 + softness - openness * (0.5 + softness + curve);
    float bottom_edge = 0.5 - softness + openness * (0.5 + softness + curve);
    
    float top_lid = 1.0 - smoothstep(top_edge - softness, top_edge + softness, uv.y);
    float bottom_lid = smoothstep(bottom_edge - softness, bottom_edge + softness, uv.y);
    
    COLOR = vec4(0.0, 0.0, 0.0, max(top_lid, bottom_lid));
}