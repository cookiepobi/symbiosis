shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
void fragment() {
    vec2 step_uv = SCREEN_PIXEL_SIZE * 3.0;
    vec3 color = texture(screen_texture, SCREEN_UV).rgb * 0.20;
    color += texture(screen_texture, SCREEN_UV + vec2(step_uv.x, 0)).rgb * 0.12;
    color += texture(screen_texture, SCREEN_UV - vec2(step_uv.x, 0)).rgb * 0.12;
    color += texture(screen_texture, SCREEN_UV + vec2(0, step_uv.y)).rgb * 0.12;
    color += texture(screen_texture, SCREEN_UV - vec2(0, step_uv.y)).rgb * 0.12;
    color += texture(screen_texture, SCREEN_UV + step_uv).rgb * 0.08;
    color += texture(screen_texture, SCREEN_UV - step_uv).rgb * 0.08;
    color += texture(screen_texture, SCREEN_UV + vec2(step_uv.x, -step_uv.y)).rgb * 0.08;
    color += texture(screen_texture, SCREEN_UV + vec2(-step_uv.x, step_uv.y)).rgb * 0.08;
    COLOR = vec4(mix(color, vec3(1.0, 0.96, 0.86), 0.025), 1.0);
}
