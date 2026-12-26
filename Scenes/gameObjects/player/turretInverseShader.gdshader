shader_type canvas_item;

uniform sampler2D screen_texture :
    hint_screen_texture, filter_nearest;

void fragment() {
    vec4 turret = texture(TEXTURE, UV);

    vec3 underneath = texture(screen_texture, SCREEN_UV).rgb;

    // Convert underlying color to grayscale
    float brightness = dot(
        underneath,
        vec3(0.299, 0.587, 0.114)
    );

    // Black becomes white, white becomes black
    float inverted = 1.0 - step(0.5, brightness);

    COLOR = vec4(vec3(inverted), turret.a);
}