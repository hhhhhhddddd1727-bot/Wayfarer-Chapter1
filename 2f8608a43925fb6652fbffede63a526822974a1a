shader_type spatial;
render_mode cull_disabled;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float ripples = pow(0.5 + 0.5*sin(world.x*5.0 + world.z*1.3 + TIME*2.0), 12.0);
	float foam = smoothstep(0.88, 0.99, sin(world.z*1.9 + TIME*1.4)*sin(world.x*4.0));
	ALBEDO = mix(vec3(0.13,0.43,0.47), vec3(0.52,0.82,0.78), ripples*0.45 + foam*0.35);
	ROUGHNESS = 0.35;
	METALLIC = 0.15;
}
