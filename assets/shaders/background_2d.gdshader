shader_type canvas_item;

// Background layer shader
// For parallax painted backgrounds

uniform sampler2D texture_albedo : source_color;
uniform float parallax_scale : hint_range(0.0, 1.0) = 0.5;
uniform vec2 parallax_offset = vec2(0.0, 0.0);

void fragment() {
	vec2 parallax_uv = UV + parallax_offset * parallax_scale;
	COLOR = texture(texture_albedo, parallax_uv);
}
