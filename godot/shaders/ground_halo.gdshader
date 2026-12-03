shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform float opacity = 0.8;
uniform float clock = 0.0;
uniform vec4 gold : source_color = vec4(0.965,0.77,0.28,1.0);
uniform vec4 cream : source_color = vec4(1.0,0.965,0.82,1.0);
void fragment() {
	vec2 p = UV-vec2(0.5);
	float distance = length(p);
	float aa = max(fwidth(distance),0.0015);
	float a = fract(clock*0.52);
	float b = fract(clock*0.52+0.5);
	float ra = mix(0.315,0.43,a);
	float rb = mix(0.315,0.43,b);
	float wa = (1.0-smoothstep(0.010,0.010+aa,abs(distance-ra)))*sin(a*3.14159);
	float wb = (1.0-smoothstep(0.013,0.013+aa,abs(distance-rb)))*sin(b*3.14159);
	float weight = wa+wb;
	ALBEDO = mix(gold.rgb,cream.rgb,wa/max(weight,0.0001));
	ALPHA = min(weight,1.0)*opacity;
}
