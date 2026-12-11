shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform float story_time = 0.0;
uniform float strength = 0.0;
uniform vec4 ember_color : source_color = vec4(1.0,.64,.19,1.0);

void fragment() {
 float edge = max(0.0,1.0-abs(UV.x-.5)*2.0);
 float core = pow(edge,5.0);
 float pulse = .75+.25*sin(UV.y*51.0-story_time*24.0+UV2.x*9.0);
 float tip = 1.0-smoothstep(.82,1.0,UV.y);
 vec3 color = mix(ember_color.rgb,vec3(.58,.43,1.0),UV2.x*.45);
 ALBEDO = mix(color,vec3(1.0,.94,.78),core*.8);
 EMISSION = ALBEDO*(1.0+core*3.5)*strength;
 ALPHA = pow(edge,1.5)*tip*pulse*strength*.82;
}
