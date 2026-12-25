shader_type canvas_item;

uniform sampler2D damage_texture : filter_nearest, repeat_disable;

// Damage thresholds
uniform float yellow_threshold : hint_range(0.0, 1.0) = 0.05;
uniform float orange_threshold : hint_range(0.0, 1.0) = 0.30;
uniform float red_threshold : hint_range(0.0, 1.0) = 0.60;
uniform float hole_threshold : hint_range(0.0, 1.0) = 0.85;

// Damage colors
uniform vec4 yellow_color : source_color = vec4(1.0, 0.85, 0.0, 1.0);
uniform vec4 orange_color : source_color = vec4(1.0, 0.35, 0.0, 1.0);
uniform vec4 red_color : source_color = vec4(1.0, 0.0, 0.0, 1.0);


void fragment() {
	vec4 base = texture(TEXTURE, UV);

	float damage = texture(damage_texture, UV).r;

	// Completely remove destroyed pixels
	if (damage >= hole_threshold) {
		discard;
	}

	// Hard color transitions
	if (damage >= red_threshold) {
		base.rgb = red_color.rgb;
	}
	else if (damage >= orange_threshold) {
		base.rgb = orange_color.rgb;
	}
	else if (damage >= yellow_threshold) {
		base.rgb = yellow_color.rgb;
	}

	COLOR = base;
}