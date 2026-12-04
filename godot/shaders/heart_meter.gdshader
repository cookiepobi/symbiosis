shader_type canvas_item;
render_mode unshaded;
uniform vec2 meter_size = vec2(100.0, 14.0);
uniform float fullness : hint_range(0.0, 1.0) = 0.35;
uniform bool vertical = false;
void fragment() {
	float axis = vertical ? 1.0-UV.y : UV.x;
	vec4 pigment = texture(TEXTURE,vec2(clamp(fullness-0.14+axis*0.28,0.0,1.0),0.5));
	float radius = min(meter_size.x,meter_size.y)*0.5;
	vec2 q = abs(UV*meter_size-meter_size*0.5)-(meter_size*0.5-vec2(radius));
	float distance = length(max(q,vec2(0.0)))+min(max(q.x,q.y),0.0)-radius;
	float edge = 1.0-smoothstep(-0.75,0.75,distance);
	// A fine paper-colored rim keeps the pigment matte and legible.
	pigment.rgb = mix(pigment.rgb,vec3(1.0,0.96,0.84),smoothstep(-1.8,-0.7,distance)*0.25);
	COLOR = vec4(pigment.rgb,pigment.a*edge);
}
