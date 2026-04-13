shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D blood_texture;
uniform vec3 tint_color : source_color = vec3(0.6, 0.0, 0.0);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.2;

void fragment() {
	vec4 blood = texture(blood_texture, UV);

	// Red tint across entire screen
	float tint_alpha = tint_strength * intensity;

	// Blood border texture
	float blood_alpha = blood.a * intensity;

	// Composite: blood border on top of red tint
	float final_alpha = clamp(tint_alpha + blood_alpha, 0.0, 1.0);
	vec3 color = mix(tint_color, blood.rgb, blood.a);

	COLOR = vec4(color, final_alpha);
}
