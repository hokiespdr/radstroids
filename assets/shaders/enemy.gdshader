
shader_type canvas_item;

uniform bool active = false;

// Hit flash
uniform vec4 hit_flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

// Damage overlay
uniform float damage_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 damage_color : source_color = vec4(0.35, 0.05, 0.05, 1.0);
uniform float damage_darkness : hint_range(0.0, 1.0) = 0.65;
uniform bool damage_reverse = false;

// Damage curve
uniform float curve_start : hint_range(0.0, 0.5) = 0.2;
uniform float curve_power : hint_range(1.0, 4.0) = 2.0;

// Outline settings
uniform vec4 color : source_color = vec4(1.0);
uniform float width : hint_range(0, 10) = 1.0;
uniform int pattern : hint_range(0, 2) = 0;
uniform bool inside = false;
uniform bool add_margins = true;
uniform vec2 number_of_images = vec2(1.0);

varying flat vec4 modulate;

void vertex() {
	modulate = COLOR;

	if (add_margins) {
		if ((UV.x <= 0.0 || UV.x >= 1.0) &&
			(UV.y <= 0.0 || UV.y >= 1.0)) {
			VERTEX += (UV * 2.0 - 1.0) * width;
		} else {
			VERTEX += sign(VERTEX) * width;
		}
	}
}

bool hasContraryNeighbour(
	vec2 uv,
	vec2 texture_pixel_size,
	vec2 image_top_left,
	vec2 image_bottom_right,
	sampler2D texture
) {
	for (float i = -ceil(width); i <= ceil(width); i++) {
		float x = abs(i) > width ? width * sign(i) : i;
		float offset;

		if (pattern == 0) {
			offset = width - abs(x);
		} else if (pattern == 1) {
			offset = floor(sqrt(pow(width + 0.5, 2.0) - x * x));
		} else {
			offset = width;
		}

		for (float j = -ceil(offset); j <= ceil(offset); j++) {
			float y = abs(j) > offset ? offset * sign(j) : j;
			vec2 xy = uv + texture_pixel_size * vec2(x, y);

			if ((xy != clamp(xy, image_top_left, image_bottom_right)
				|| texture(texture, xy).a <= 0.0) == inside) {
				return true;
			}
		}
	}

	return false;
}

void fragment() {
	vec2 uv = UV;

	vec2 image_top_left =
		floor(uv * number_of_images) / number_of_images;

	vec2 image_bottom_right =
		image_top_left + vec2(1.0) / number_of_images;

	if (add_margins) {
		vec2 texture_pixel_size = vec2(1.0) /
			(vec2(1.0) / TEXTURE_PIXEL_SIZE +
			vec2(width * 2.0) * number_of_images);

		uv = (uv - texture_pixel_size * width - image_top_left)
			* TEXTURE_PIXEL_SIZE / texture_pixel_size + image_top_left;

		if (uv != clamp(uv, image_top_left, image_bottom_right)) {
			COLOR.a = 0.0;
		} else {
			COLOR = texture(TEXTURE, uv) * modulate;
		}
	} else {
		COLOR = texture(TEXTURE, uv) * modulate;
	}

	// Damage progression curve
	float adjusted_damage;

	if (damage_amount <= curve_start) {
		adjusted_damage = damage_amount;
	} else {
		float progress = (damage_amount - curve_start) /
			(1.0 - curve_start);

		adjusted_damage = curve_start +
			(1.0 - curve_start) *
			pow(progress, 0.65);
	}

	// Damage overlay
	float damage_uv = damage_reverse ? 1.0 - UV.x : UV.x;

	float damage_edge = 0.005;

	float damage_mask = 1.0 - smoothstep(
		adjusted_damage - damage_edge,
		adjusted_damage + damage_edge,
		damage_uv
	);

	vec3 damaged_color = mix(
		COLOR.rgb,
		damage_color.rgb,
		damage_darkness
	);

	COLOR.rgb = mix(
		COLOR.rgb,
		damaged_color,
		damage_mask
	);

	// Calculate outline
	bool has_outline = (COLOR.a > 0.0) == inside &&
		hasContraryNeighbour(
			uv,
			TEXTURE_PIXEL_SIZE,
			image_top_left,
			image_bottom_right,
			TEXTURE
		);

	if (has_outline) {
		COLOR.rgb = inside
			? mix(COLOR.rgb, color.rgb * modulate.rgb,
				color.a * modulate.a)
			: color.rgb * modulate.rgb;

		COLOR.a += (1.0 - COLOR.a) * color.a * modulate.a;
	}

	// Hit flash (affects sprite AND outline)
	if (active) {
		COLOR.rgb = mix(
			COLOR.rgb,
			hit_flash_color.rgb,
			hit_flash_color.a
		);
	}
}
