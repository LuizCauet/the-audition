shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec3 blood_color : source_color = vec3(0.6, 0.0, 0.0);
uniform float softness : hint_range(0.05, 1.0) = 0.4;
uniform float pulse_speed : hint_range(0.0, 10.0) = 3.0;
uniform float pulse_amount : hint_range(0.0, 0.1) = 0.05;

void fragment() {
	// Distance from nearest edge (0 at edge, 0.5 at center)
	vec2 edge_dist = min(UV, 1.0 - UV);
	float d = min(edge_dist.x, edge_dist.y);

	// Vignette mask: 0 at edges, 1 at center
	// The threshold shrinks as intensity grows, making the red creep inward
	float inner_edge = mix(0.0, 0.35, intensity);
	float mask = smoothstep(0.0, inner_edge * softness, d - (inner_edge * (1.0 - softness)));

	// Subtle heartbeat pulse
	float pulse = 1.0 + sin(TIME * pulse_speed) * pulse_amount;
	float alpha = (1.0 - mask) * intensity * pulse;

	COLOR = vec4(blood_color, clamp(alpha, 0.0, 1.0));
}
