
shader_type canvas_item;
render_mode blend_mix;

uniform sampler2D damage_texture : filter_nearest, repeat_disable;

uniform float damage_grid_size = 64.0;

uniform vec2 nose_uv;
uniform vec2 left_uv;
uniform vec2 right_uv;

// Destruction
uniform float damage_threshold : hint_range(0.0, 1.0) = 0.85;

// Pixel chipping: 2x2 clusters
uniform float chip_size : hint_range(1.0, 16.0) = 7.5;
uniform float chip_pixel_size = 2.0;
uniform float chip_strength : hint_range(0.0, 1.0) = 1.0;

// Three hard-cutoff damage stages
uniform float stage_1_threshold = 0.15;
uniform float stage_2_threshold = 0.35;
uniform float stage_3_threshold = 0.60;

// Dithering density
uniform float stage_1_density = 0.25;
uniform float stage_2_density = 0.50;
uniform float stage_3_density = 0.75;


float cross2(vec2 a, vec2 b) {
	return a.x * b.y - a.y * b.x;
}


float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}


// 4x4 Bayer dithering pattern
float bayer4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));

	int index = x + y * 4;

	float values[16] = float[16](
		0.0, 8.0, 2.0, 10.0,
		12.0, 4.0, 14.0, 6.0,
		3.0, 11.0, 1.0, 9.0,
		15.0, 7.0, 13.0, 5.0
	);

	return values[index] / 16.0;
}


vec3 get_barycentric(vec2 p) {
	vec2 v0 = left_uv - nose_uv;
	vec2 v1 = right_uv - nose_uv;
	vec2 v2 = p - nose_uv;

	float denom = cross2(v0, v1);

	float v = cross2(v2, v1) / denom;
	float w = cross2(v0, v2) / denom;
	float u = 1.0 - v - w;

	return vec3(u, v, w);
}


void fragment() {
	vec4 original = texture(TEXTURE, UV);

	if (original.a <= 0.001) {
		discard;
	}

	vec3 bary = get_barycentric(UV);

	if (
		bary.x < -0.001 ||
		bary.y < -0.001 ||
		bary.z < -0.001
	) {
		COLOR = original;
	} else {

		// Convert barycentric coordinates to damage-grid coordinates.
		float depth = 1.0 - bary.x;

		float lateral = 0.5;

		if (depth > 0.0001) {
			lateral = bary.z / depth;
		}

		vec2 grid_position = vec2(
			clamp(lateral, 0.0, 1.0),
			clamp(depth, 0.0, 1.0)
		) * (damage_grid_size - 1.0);

		vec2 damage_uv = (
			grid_position + vec2(0.5)
		) / damage_grid_size;

		float damage = texture(damage_texture, damage_uv).r;

		// Fully destroyed sections.
		if (damage >= damage_threshold) {
			discard;
		}

		// Select one of three discrete damage stages.
		float dither_density = 0.0;

		if (damage >= stage_3_threshold) {
			dither_density = stage_3_density;
		} else if (damage >= stage_2_threshold) {
			dither_density = stage_2_density;
		} else if (damage >= stage_1_threshold) {
			dither_density = stage_1_density;
		}

		// 1x1 dithering: every grid coordinate gets its own pattern value.
		vec2 dither_position = floor(grid_position);

		float dither_value = bayer4(dither_position);

		vec3 final_color = original.rgb;

		if (dither_value < dither_density) {
			final_color = vec3(0.0);
		}

		// 2x2 pixel chipping clusters.
		vec2 chip_position = floor(
			grid_position / max(chip_pixel_size, 1.0)
		);

		vec2 chip_cell = floor(
			chip_position / max(chip_size / chip_pixel_size, 1.0)
		);

		float random_value = hash21(chip_cell);

		float chip_start = 0.55 + random_value * 0.30;

		float chip_threshold = mix(
			1.0,
			chip_start,
			chip_strength
		);

		if (damage >= chip_threshold) {
			discard;
		}

		COLOR = vec4(final_color, original.a);
	}
}
