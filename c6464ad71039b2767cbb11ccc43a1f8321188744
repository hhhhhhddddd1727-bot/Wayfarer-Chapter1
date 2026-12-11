shader_type spatial;
render_mode cull_disabled;
uniform float travel_clock = 0.0;
uniform float motion = 0.0;
void vertex() {
 float hem = UV.y;
 VERTEX.x += sin(travel_clock*3.6+UV.y*5.0)*hem*hem*(.008+.035*motion);
 VERTEX.z -= sin(travel_clock*4.1+UV.y*4.0)*hem*hem*(.006+.045*motion);
}
void fragment() {
 float weave = .96+.04*sin(UV.x*110.0)*sin(UV.y*130.0);
 ALBEDO = vec3(.105,.22,.13)*weave;
 ROUGHNESS = .93;
}
