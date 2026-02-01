shader_type spatial;
render_mode cull_back, diffuse_toon, specular_toon;

// Painterly character shader
// Cel-shading with soft edges for hand-painted look

uniform sampler2D albedo_texture : source_color;
uniform sampler2D normal_texture : hint_normal;
uniform vec4 shadow_color : source_color = vec4(0.2, 0.15, 0.25, 1.0);
uniform float shadow_threshold : hint_range(0.0, 1.0) = 0.4;
uniform float shadow_smoothness : hint_range(0.0, 0.5) = 0.1;
uniform float rim_amount : hint_range(0.0, 1.0) = 0.3;
uniform vec4 rim_color : source_color = vec4(1.0, 0.95, 0.9, 1.0);

void fragment() {
	vec4 albedo = texture(albedo_texture, UV);
	ALBEDO = albedo.rgb;
	ALPHA = albedo.a;
	
	// Normal map
	NORMAL_MAP = texture(normal_texture, UV).rgb;
}

void light() {
	// Cel-shading with smooth transition
	float NdotL = dot(NORMAL, LIGHT);
	float shadow = smoothstep(shadow_threshold - shadow_smoothness, 
							  shadow_threshold + shadow_smoothness, 
							  NdotL * 0.5 + 0.5);
	
	// Mix between shadow and lit color
	vec3 shaded = mix(shadow_color.rgb * ALBEDO, ALBEDO, shadow);
	
	// Rim lighting for depth
	float rim = 1.0 - dot(NORMAL, VIEW);
	rim = pow(rim, 3.0) * rim_amount;
	
	DIFFUSE_LIGHT += shaded * ATTENUATION * LIGHT_COLOR;
	DIFFUSE_LIGHT += rim * rim_color.rgb * ATTENUATION;
}
