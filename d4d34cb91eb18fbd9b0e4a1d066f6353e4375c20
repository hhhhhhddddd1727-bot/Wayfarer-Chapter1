shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
void fragment() {
 float edge = pow(max(0.0,1.0-abs(UV.x-.5)*2.0),2.0);
 float fade = sin(UV.y*3.14159265);
 ALBEDO = vec3(1.0,.67,.29);
 ALPHA = edge*fade*.018;
}
