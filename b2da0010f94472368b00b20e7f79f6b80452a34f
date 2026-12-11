shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform float story_time = 0.0;
uniform float strength = 0.0;
uniform vec4 blast_color : source_color = vec4(1.0,.77,.34,1.0);

void fragment() {
 float rim = pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),3.4);
 float ribs = pow(max(0.0,sin(UV.y*82.0+sin(UV.x*48.0)*.6-story_time*5.0)),12.0);
 ALBEDO = blast_color.rgb;
 EMISSION = blast_color.rgb*(rim*2.0+ribs*.15)*strength;
 ALPHA = (rim*.23+ribs*.027)*strength;
}
