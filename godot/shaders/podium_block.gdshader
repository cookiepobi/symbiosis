shader_type spatial;
render_mode specular_disabled;
uniform int rank_style = 0;
uniform float half_height = 6.0;
varying vec3 local_point;
varying vec3 local_normal;
float random_cell(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void vertex() { local_point = VERTEX; local_normal = NORMAL; }
void fragment() {
	vec3 n = abs(local_normal);
	vec2 plane = n.y>0.7 ? local_point.xz : (n.x>n.z ? vec2(local_point.z,half_height-local_point.y) : vec2(local_point.x,half_height-local_point.y));
	vec3 base = rank_style == 0 ? vec3(.96,.85,.53) : (rank_style == 1 ? vec3(.73,.73,.72) : vec3(.71,.39,.27));
	if (rank_style>0) {
		vec2 grid = plane/vec2(.67,.30);
		grid.x += mod(floor(grid.y),2.0)*.5;
		vec2 f = fract(grid);
		float brick = step(.035,f.x)*step(.055,f.y)*step(f.x,.965)*step(f.y,.945);
		vec3 mortar = rank_style == 1 ? vec3(.48,.46,.47) : vec3(.43,.32,.30);
		float variation = (random_cell(floor(grid))-.5)*.12;
		base += vec3(variation);
		base += vec3(.055)*step(.84,f.y)*brick;
		base = mix(mortar,base,brick);
	} else {
		float line = smoothstep(.985,1.0,sin(plane.x*3.8+sin(plane.y*2.3)))*.035;
		base += vec3(line);
	}
	ALBEDO = base;
	ROUGHNESS = 1.0;
}
