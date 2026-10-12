shader_type spatial;
render_mode diffuse_burley;

// Original metre-scaled masonry, slate and patinated trim. Coordinates remain
// stable on merged geometry and require no external texture or UV unwrap.
uniform vec4 base_color : source_color = vec4(0.7,0.7,0.7,1.0);
uniform int surface_kind = 0; // 0 ashlar, 1 slate, 2 bronze, 3 floor inlay
varying vec3 surface_position;
varying vec3 surface_normal;

float hash21(vec2 p) {
 return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}

void vertex() {
 surface_position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
 surface_normal = normalize(mat3(MODEL_MATRIX)*NORMAL);
}

void fragment() {
 vec3 n = abs(normalize(surface_normal));
 vec2 plane = n.y > 0.65 ? surface_position.xz :
  (n.x > n.z ? surface_position.zy : surface_position.xy);
 float noise = hash21(floor(plane*22.0));
 vec3 color = base_color.rgb;
 float rough = 0.82;
 if (surface_kind == 2) {
  float patina = smoothstep(0.73,0.95,hash21(floor(plane*3.0)));
  color *= 0.90+noise*0.025;
  color = mix(color,vec3(0.16,0.26,0.25),patina*0.17);
  METALLIC = 0.67;
  rough = 0.32+patina*0.25;
 } else {
  vec2 size = surface_kind == 1 ? vec2(0.43,0.30) :
   (surface_kind == 3 ? vec2(1.45,1.45) : vec2(1.22,0.59));
  if (surface_kind == 1) plane = surface_position.xz;
  vec2 p = plane/size;
  if (surface_kind != 3) p.x += mod(floor(p.y),2.0)*0.5;
  vec2 cell = floor(p);
  vec2 f = fract(p);
  vec2 edge = min(f,1.0-f)*size;
  float distance_to_joint = min(edge.x,edge.y);
  float pixel = fwidth(distance_to_joint);
  float joint = 1.0-smoothstep(0.012,0.032+pixel,distance_to_joint);
  float tone = 0.86+hash21(cell)*0.20;
  color *= tone*(0.98+noise*0.025);
  color = mix(color,color*0.47,joint*0.65);
  if (surface_kind == 1) {
   color = mix(color,color*0.56,1.0-smoothstep(0.018,0.052,edge.y));
   rough = 0.66;
  }
  if (surface_kind == 3) {
   float border = 1.0-smoothstep(0.026,0.045+pixel,min(edge.x,edge.y));
   color = mix(color,vec3(0.23,0.25,0.27),border*0.45);
   rough = 0.57;
  }
 }
 ALBEDO = color;
 ROUGHNESS = rough;
 SPECULAR = 0.35;
}
