shader_type spatial;
render_mode cull_disabled;
uniform vec4 root_color : source_color = vec4(0.24,0.39,0.15,1.0);
uniform vec4 tip_color : source_color = vec4(0.61,0.69,0.33,1.0);
varying float height_mix;
void vertex() {
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	height_mix=UV.y;
	float breeze=sin(world.x*0.60+world.z*0.31+TIME*1.35)*0.028;
	breeze+=sin(world.x*0.21+TIME*0.9)*0.020;
	VERTEX.x+=breeze*UV.y*UV.y;
	float distance_to_camera=length((VIEW_MATRIX*vec4(world,1.0)).xyz);
	VERTEX.y*=1.0-smoothstep(48.0,68.0,distance_to_camera);
}
void fragment() {
	ALBEDO=mix(root_color.rgb,tip_color.rgb,smoothstep(0.0,1.0,height_mix))*COLOR.rgb;
	ROUGHNESS=1.0;
}
