shader_type canvas_item;
// Display the approved original without its white presentation canvas.
void fragment() {
    vec4 ink = texture(TEXTURE, UV);
    float paper = min(ink.r, min(ink.g, ink.b));
    ink.a *= 1.0 - smoothstep(0.975, 0.998, paper);
    COLOR = ink;
}
