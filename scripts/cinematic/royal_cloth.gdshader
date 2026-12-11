shader_type spatial;
uniform sampler2D costume_texture : source_color, filter_linear_mipmap;
uniform vec4 cloth_color : source_color = vec4(.75,.78,.82,1.0);
void fragment() {
 vec3 original = texture(costume_texture,UV).rgb;
 // Preserve skin, hair, gloves and leather from the licensed atlas. Only the
 // green fabric receives the royal costume palette; no shared atlas is edited.
 float fabric = smoothstep(.02,.07,original.g-max(original.r,original.b));
 vec3 cloth = cloth_color.rgb*(.65+original.g*.7);
 ALBEDO = mix(original,cloth,fabric);
 ROUGHNESS = .77;
}
