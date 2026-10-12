shader_type spatial;
uniform sampler2D fabric_texture : source_color, filter_linear_mipmap;
uniform vec4 cloth_color : source_color = vec4(0.9,0.87,0.8,1.0);
void fragment() {
 vec3 sample_color = texture(fabric_texture,UV).rgb;
 float value = dot(sample_color,vec3(.2126,.7152,.0722));
 // Preserve the dark seams/belts, recolor the fabric without painting skin.
 float fabric = smoothstep(.06,.19,value);
 ALBEDO = mix(sample_color,cloth_color.rgb*clamp(sqrt(value)*1.25,.2,1.0),fabric);
 ROUGHNESS = .86;
}
