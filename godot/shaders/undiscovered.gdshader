shader_type canvas_item;
render_mode unshaded;
void fragment() {
	float silhouette = texture(TEXTURE, UV).a;
	COLOR = vec4(0.48, 0.49, 0.47, silhouette * 0.42);
}
