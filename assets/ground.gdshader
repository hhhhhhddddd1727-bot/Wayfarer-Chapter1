shader_type spatial;
render_mode cull_back;
uniform vec4 grass_dark : source_color = vec4(0.25,0.40,0.19,1.0);
uniform vec4 grass_light : source_color = vec4(0.47,0.59,0.28,1.0);
uniform vec4 earth_color : source_color = vec4(0.60,0.43,0.25,1.0);
uniform vec4 path_segments[64];
uniform float path_widths[64];
uniform int path_count = 0;
uniform vec4 lots[3];
varying vec3 world;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p) {
	vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
void fragment() {
	vec2 p=world.xz;
	float broad=noise(p*0.085)*0.65+noise(p*0.26)*0.35;
	float fine=noise(p*3.7);
	vec3 grass=mix(grass_dark.rgb,grass_light.rgb,smoothstep(0.12,0.87,broad));
	float edge=1000.0;
	for(int i=0;i<path_count;i++) {
		vec2 a=path_segments[i].xy, b=path_segments[i].zw;
		vec2 d=b-a;
		float t=clamp(dot(p-a,d)/dot(d,d),0.0,1.0);
		edge=min(edge,length(p-a-d*t)-path_widths[i]*0.5);
	}
	for(int i=0;i<3;i++) {
		vec2 q=abs(p-lots[i].xy)-lots[i].zw;
		float distance_to_lot=length(max(q,vec2(0)))+min(max(q.x,q.y),0.0);
		edge=min(edge,distance_to_lot-0.30);
	}
	edge+=(noise(p*1.8)-0.5)*0.52+(noise(p*6.0)-0.5)*0.12;
	float dirt=1.0-smoothstep(-0.20,0.55,edge);
	vec3 earth=earth_color.rgb*mix(0.86,1.10,noise(p*0.85));
	float pebbles=smoothstep(0.84,0.94,fine)*0.10;
	ALBEDO=mix(grass*(0.97+fine*0.06),earth+pebbles,dirt);
	ROUGHNESS=0.95;
}
