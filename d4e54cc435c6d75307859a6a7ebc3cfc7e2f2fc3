shader_type spatial;
render_mode diffuse_burley;
varying vec3 river_position;
void vertex() {
 river_position = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
 float ripple = sin(river_position.x*1.4+TIME*.75+sin(river_position.z*.48))*
  sin(river_position.z*2.6-TIME*.9);
 float broad = sin(river_position.x*.18+river_position.z*.31+TIME*.4);
 ALBEDO = mix(vec3(.10,.25,.28),vec3(.24,.43,.46),ripple*.15+broad*.15+.5);
 ROUGHNESS = .27;
 METALLIC = .3;
 NORMAL_MAP = normalize(vec3(ripple*.09,broad*.06,1.0))*.5+.5;
 NORMAL_MAP_DEPTH = .4;
}
