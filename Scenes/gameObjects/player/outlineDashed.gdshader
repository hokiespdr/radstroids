shader_type canvas_item;
render_mode blend_mix;

// Outline
uniform vec4 outline_color : source_color = vec4(1.0);
uniform float outline_width : hint_range(1.0, 20.0) = 3.0;

// Dashes
uniform float dash_count : hint_range(4.0, 100.0) = 32.0;
uniform float dash_gap : hint_range(0.05, 0.95) = 0.35;
uniform float dash_speed : hint_range(-5.0, 5.0) = 1.0;

// Smoothness
uniform float smoothness : hint_range(0.01, 1.0) = 0.15;

// Independent shader clock
uniform float shader_time = 0.0;


void fragment() {
    // Original sprite alpha
    float original_alpha = texture(TEXTURE, UV).a;

    // Find surrounding sprite pixels
    float surrounding_alpha = 0.0;

    for (int i = 0; i < 32; i++) {
        float angle = float(i) * 6.28318530718 / 32.0;

        vec2 direction = vec2(
            cos(angle),
            sin(angle)
        );

        vec2 sample_uv = UV +
            direction * outline_width * TEXTURE_PIXEL_SIZE;

        float sample_alpha = texture(TEXTURE, sample_uv).a;

        surrounding_alpha = max(
            surrounding_alpha,
            sample_alpha
        );
    }

    // Only render outside the sprite
    float outline_alpha = surrounding_alpha * (1.0 - original_alpha);

    // Calculate angular position
    vec2 centered_uv = UV - vec2(0.5);

    float angle = atan(centered_uv.y, centered_uv.x);

    float perimeter_position = fract(
        angle / 6.28318530718 + 0.5
        - shader_time * dash_speed * 0.1
    );

    // Dash pattern
    float dash_position = fract(
        perimeter_position * dash_count
    );

    float dash_mask = 1.0 - smoothstep(
        dash_gap - smoothness,
        dash_gap + smoothness,
        dash_position
    );

    // Final outline
    float final_alpha = outline_alpha * dash_mask;

    COLOR = vec4(
        outline_color.rgb,
        final_alpha * outline_color.a
    );
}